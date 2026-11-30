// heatmap_canvas.dart — 商家物价热力图画布（flutter_map 统一渲染）。
// 每商家一个着色圆点（按价格分位分档：绿→红），点击弹出商家名+价格+样本数。
// 不复用 MerchantMapView：那是商家列表形态（药丸标记/常用地点/定位），
// 热力是对比页专属形态，独立组件避免双端（iOS 原生地图）回归风险。
// 底图图层从 mapConfigProvider 取默认层（与商家地图同一套瓦片配置）。

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show Factory;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' as latlong;

import '../../../core/geo/coordinate_transform.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_bottom_sheet.dart' show showAppBottomSheet;
import '../../../shared/widgets/map_attribution.dart';
import '../../../shared/utils/currency_fmt.dart';
import '../../merchants/providers/map_config_provider.dart';
// iOS 用苹果地图 SDK（与商家地图一致）；Android 用 flutter_map
import 'package:apple_maps_flutter/apple_maps_flutter.dart' as apple;

class HeatmapPoint {
  final int merchantId;
  final String name;
  final double latitude;
  final double longitude;
  final double price;
  final bool isStale;
  final int sampleCount;
  final double? priceIndex;

  const HeatmapPoint({
    required this.merchantId,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.price,
    required this.isStale,
    required this.sampleCount,
    this.priceIndex,
  });

  factory HeatmapPoint.fromJson(Map<String, dynamic> json) {
    double toDouble(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0;
    }

    return HeatmapPoint(
      merchantId: (json['merchant_id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      latitude: toDouble(json['latitude']),
      longitude: toDouble(json['longitude']),
      price: toDouble(json['price']),
      isStale: json['is_stale'] == true,
      sampleCount: (json['sample_count'] as num?)?.toInt() ?? 0,
      priceIndex:
          json['price_index'] == null ? null : toDouble(json['price_index']),
    );
  }
}

class HeatmapBuckets {
  final double? p25;
  final double? p50;
  final double? p75;
  final double? p90;

  const HeatmapBuckets({this.p25, this.p50, this.p75, this.p90});

  factory HeatmapBuckets.fromJson(Map<String, dynamic> json) {
    double? toDouble(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString());
    }

    return HeatmapBuckets(
      p25: toDouble(json['p25']),
      p50: toDouble(json['p50']),
      p75: toDouble(json['p75']),
      p90: toDouble(json['p90']),
    );
  }

  bool get hasData => p50 != null;
}

const List<Color> kHeatmapColors = [
  Color(0xFF2E7D32), // 绿 ≤p25
  Color(0xFF7CB342), // 浅绿 p25-p50
  Color(0xFFF9A825), // 黄 p50-p75
  Color(0xFFEF6C00), // 橙 p75-p90
  Color(0xFFC62828), // 红 >p90
];

Color heatmapColorFor(double price, HeatmapBuckets? buckets) {
  return kHeatmapColors[heatmapColorIndexFor(price, buckets)];
}

/// 价格 → 分档色索引（0..4）。iOS 侧按索引生成位图标记，与 Android 同色。
int heatmapColorIndexFor(double price, HeatmapBuckets? buckets) {
  if (buckets == null || !buckets.hasData) return 1;
  final b = buckets;
  if (price <= (b.p25 ?? b.p50!)) return 0;
  if (price <= b.p50!) return 1;
  if (price <= (b.p75 ?? b.p50!)) return 2;
  if (price <= (b.p90 ?? b.p75 ?? b.p50!)) return 3;
  return 4;
}

class HeatmapCanvas extends ConsumerStatefulWidget {
  final List<HeatmapPoint> points;
  final HeatmapBuckets? buckets;
  final bool loading;
  final bool overallMode; // overall=显示物价指数；item=显示价格
  final String userCurrency;
  final fm.TileProvider? tileProvider; // 测试注入内存瓦片

  const HeatmapCanvas({
    super.key,
    required this.points,
    this.buckets,
    this.loading = false,
    this.overallMode = false,
    this.userCurrency = 'CNY',
    this.tileProvider,
  });

  @override
  ConsumerState<HeatmapCanvas> createState() => _HeatmapCanvasState();
}

class _HeatmapCanvasState extends ConsumerState<HeatmapCanvas> {
  /// [apple.AppleMap] 是平台视图；在 ListView / TabBarView 等滚动容器内，
  /// 必须用 eager 手势识别器赢得手势竞技场，否则拖动与双指缩放会被父级
  /// 滚动消费（与商家地图 apple_merchant_map 同一手法）。
  final Set<Factory<OneSequenceGestureRecognizer>> _gestureRecognizers = {
    Factory<EagerGestureRecognizer>(() => EagerGestureRecognizer()),
  };

  /// 热力点视觉直径（逻辑像素）。按「屏幕恒定大小」渲染：缩小地图时圆在地理
  /// 尺度上自动变大、放大时变小，肉眼大小始终一致（用户定调：不要放大才变大）。
  /// 基准值取 24（web 端 circleMarker radius 9 的 2 倍左右），比之前的 36 收敛。
  static const double _dotPx = 24;

  /// Android 标记的触控区（点按热区大于视觉点，保证可点）。
  static const double _hitPx = 40;

  final fm.MapController _mapController = fm.MapController();
  apple.AppleMapController? _appleController;

  /// iOS 标记图标缓存（颜色索引 + dpr → 位图）。MapKit 的 annotation 图标是
  /// **屏幕固定像素**，天然满足「缩小时不变小、放大时不变大」，无需任何 zoom 换算。
  final Map<String, apple.BitmapDescriptor> _iconCache = {};
  final Set<String> _iconsBuilding = {};
  List<HeatmapPoint> _lastFitPoints = const [];
  String _lastFitSignature = '';

  /// 本次渲染是否需要 WGS84→GCJ02（与商家地图同一口径）。
  bool _lastGcj = false;

  /// 点集/坐标口径变化（首载、切模式、换实体、换底图）时重新 fit 全部点。
  void _refitIfNeeded(List<HeatmapPoint> points, bool gcj) {
    final sig = '${gcj ? 'g' : 'w'}|'
        '${points.map((p) => '${p.latitude},${p.longitude}').join('|')}';
    if (sig == _lastFitSignature) return;
    _lastFitSignature = sig;
    _lastFitPoints = points;
    _lastGcj = gcj;
    if (points.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyFit());
  }

  /// 入库坐标（WGS84）→ 显示坐标。中国区底图（Apple 地图 / 高德 / 腾讯瓦片）
  /// 是 GCJ02，直接画会偏移约 500m——商家地图也是同一套转换。
  (double, double) _display(double lat, double lng) =>
      _lastGcj ? wgs84ToGcj02(lat, lng) : (lat, lng);

  /// MapKit 初始中心（无点时给中国中部默认值）。
  apple.LatLng _initialAppleTarget(List<HeatmapPoint> points) {
    if (points.isEmpty) return const apple.LatLng(34.5, 113.6);
    final (lat, lng) =
        _display(points.first.latitude, points.first.longitude);
    return apple.LatLng(lat, lng);
  }

  /// MapKit 没有初次 fit API，用 moveCamera(newLatLngBounds) 实现。
  /// iOS 分支依赖 [onMapCreated] 后 controller 才可用：这里 controller
  /// 未就绪时直接返回，[onMapCreated] 会再调一次。
  void _applyFit() {
    final points = _lastFitPoints;
    if (!mounted || points.isEmpty) return;
    final display = [
      for (final p in points) _display(p.latitude, p.longitude),
    ];
    if (Platform.isIOS) {
      final c = _appleController;
      if (c == null) return;
      if (points.length == 1) {
        // 零面积 bounds 对 MapKit 不可靠，单点直接定位到固定缩放。
        c
            .moveCamera(apple.CameraUpdate.newLatLngZoom(
              apple.LatLng(display.first.$1, display.first.$2),
              13,
            ));
        return;
      }
      double minLat = display.first.$1, maxLat = minLat;
      double minLng = display.first.$2, maxLng = minLng;
      for (final (lat, lng) in display) {
        minLat = math.min(minLat, lat);
        maxLat = math.max(maxLat, lat);
        minLng = math.min(minLng, lng);
        maxLng = math.max(maxLng, lng);
      }
      c
          .moveCamera(apple.CameraUpdate.newLatLngBounds(
            apple.LatLngBounds(
              southwest: apple.LatLng(minLat, minLng),
              northeast: apple.LatLng(maxLat, maxLng),
            ),
            48,
          ));
    } else {
      _mapController.fitCamera(fm.CameraFit.coordinates(
        coordinates: [
          for (final (lat, lng) in display) latlong.LatLng(lat, lng),
        ],
        padding: const EdgeInsets.all(48),
        maxZoom: 13,
      ));
    }
  }

  /// 图标缓存键：颜色分档 + dpr（`build` 里取不到 dpr 时用默认 3）。
  String _iconKey(HeatmapPoint p, [double? dpr]) {
    final ratio = dpr ?? MediaQuery.devicePixelRatioOf(context);
    return '${heatmapColorIndexFor(p.price, widget.buckets)}'
        '@${ratio.toStringAsFixed(2)}';
  }

  /// 生成/复用分档圆点位图（白描边 + 填充色），像素尺寸 = [_dotPx] × dpr。
  Future<void> _ensureIcons(List<HeatmapPoint> points, double dpr) async {
    final needed = {
      for (final p in points) heatmapColorIndexFor(p.price, widget.buckets),
    };
    var changed = false;
    for (final idx in needed) {
      final key = '$idx@${dpr.toStringAsFixed(2)}';
      if (_iconCache.containsKey(key) || !_iconsBuilding.add(key)) continue;
      try {
        _iconCache[key] = await _buildDotIcon(idx, dpr);
        changed = true;
      } catch (e) {
        debugPrint('[heatmap] icon build failed: $e');
      } finally {
        _iconsBuilding.remove(key);
      }
    }
    if (changed && mounted) setState(() {});
  }

  Future<apple.BitmapDescriptor> _buildDotIcon(int colorIndex, double dpr) async {
    final px = (_dotPx * dpr).round();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final center = Offset(px / 2, px / 2);
    final radius = px / 2 - 1.5 * dpr;
    canvas.drawCircle(
        center, radius, Paint()..color = kHeatmapColors[colorIndex]);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * dpr
        ..color = Colors.white,
    );
    final image = await recorder.endRecording().toImage(px, px);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return apple.BitmapDescriptor.fromBytes(data!.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final mapCfg = ref.watch(mapConfigProvider);
    final layer = mapCfg.layers.isEmpty
        ? null
        : (mapCfg.layers.where((o) => o.id == mapCfg.defaultId).firstOrNull ??
            mapCfg.layers.first);
    final points = widget.points
        .where((p) => p.latitude != 0 || p.longitude != 0)
        .toList();
    // iOS 走 Apple 地图（中国区数据是 GCJ02）；Android 看当前瓦片层标志。
    final gcj = Platform.isIOS ? true : (layer?.gcj02 ?? false);
    _refitIfNeeded(points, gcj);
    if (Platform.isIOS && points.isNotEmpty) {
      // 位图标记按需生成（与 dpr 绑定），生成完成后 setState 补画
      final dpr = MediaQuery.devicePixelRatioOf(context);
      if (!_iconCache.containsKey(_iconKey(points.first, dpr)) ||
          points.any((p) => !_iconCache.containsKey(_iconKey(p, dpr)))) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _ensureIcons(points, dpr);
        });
      }
    }

    // iOS：苹果地图 SDK（与商家地图一致）；点用 annotation 位图（屏幕固定尺寸）
    if (Platform.isIOS) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 420,
              child: apple.AppleMap(
                gestureRecognizers: _gestureRecognizers,
                initialCameraPosition: apple.CameraPosition(
                  target: _initialAppleTarget(points),
                  zoom: 10,
                ),
                onMapCreated: (c) {
                  _appleController = c;
                  // points 先于平台视图就绪的情况：创建后立即补一次 fit
                  _applyFit();
                },
                // 用 annotation 图标（屏幕固定尺寸）而不是米制 Circle：
                // 米制圆在缩小地图时会小到看不见、放大时又过大（用户实测反馈）。
                annotations: {
                  for (final p in points)
                    if (_iconCache[_iconKey(p)]
                        case final icon?) // 图标未生成时先不画（毫秒级）
                      apple.Annotation(
                        annotationId: apple.AnnotationId('heat-${p.merchantId}'),
                        position: apple.LatLng(
                          _display(p.latitude, p.longitude).$1,
                          _display(p.latitude, p.longitude).$2,
                        ),
                        icon: icon,
                        anchor: const Offset(0.5, 0.5),
                        onTap: () => _showPointSheet(p),
                      ),
                },
              ),
            ),
          ),
          if (widget.buckets != null && widget.buckets!.hasData)
            _buildLegend(theme),
          // 审图号/来源角标（自然资办函〔2024〕972 号），与商家地图一致
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MapAttribution(
                layerId: Platform.isIOS ? 'apple' : (layer?.id ?? '')),
          ),
          if (widget.loading)
            const Positioned.fill(
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      );
    }

    // Android / 其它平台：flutter_map
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 420,
            child: points.isEmpty
                ? Center(
                    child: Text(l10n.compareHeatmapEmpty,
                        style: theme.textTheme.bodyMedium),
                  )
                : fm.FlutterMap(
                    mapController: _mapController,
                    options: const fm.MapOptions(
                      initialCenter: latlong.LatLng(34.5, 113.6),
                      initialZoom: 10,
                    ),
                    children: [
                      if (layer != null)
                        fm.TileLayer(
                          urlTemplate: layer.urlTemplate,
                          subdomains: layer.subdomains,
                          tms: layer.tms,
                          userAgentPackageName: 'livecalc_mobile',
                          tileProvider: widget.tileProvider,
                        ),
                      fm.MarkerLayer(
                        markers: [
                          for (final p in points)
                            fm.Marker(
                              key: ValueKey('heat-${p.merchantId}'),
                              point: latlong.LatLng(
                                _display(p.latitude, p.longitude).$1,
                                _display(p.latitude, p.longitude).$2,
                              ),
                              // 触控区大于视觉点：点按好点，视觉不臃肿
                              width: _hitPx,
                              height: _hitPx,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _showPointSheet(p),
                                child: Center(
                                  child: SizedBox(
                                    width: _dotPx,
                                    height: _dotPx,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: heatmapColorFor(
                                                p.price, widget.buckets)
                                            .withValues(alpha: 0.75),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
        // 图例（iOS / flutter_map 分支共用）
        if (widget.buckets != null && widget.buckets!.hasData)
          _buildLegend(theme),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: MapAttribution(layerId: layer?.id ?? ''),
        ),
        if (widget.loading)
          const Positioned.fill(
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }

  /// 分档图例（右下角浮层）。
  Widget _buildLegend(ThemeData theme) {
    return Positioned(
      right: 8,
      bottom: 8,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [
            BoxShadow(blurRadius: 4, color: Colors.black26),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _legendRow(theme, 0, _fmtBucket(widget.buckets!.p25, '≤')),
            _legendRow(theme, 1,
                '${_fmtVal(widget.buckets!.p25)} ~ ${_fmtVal(widget.buckets!.p50)}'),
            _legendRow(theme, 2,
                '${_fmtVal(widget.buckets!.p50)} ~ ${_fmtVal(widget.buckets!.p75)}'),
            _legendRow(theme, 3,
                '${_fmtVal(widget.buckets!.p75)} ~ ${_fmtVal(widget.buckets!.p90)}'),
            _legendRow(theme, 4, _fmtBucket(widget.buckets!.p90, '>')),
          ],
        ),
      ),
    );
  }

  String _fmtVal(double? v) {
    if (v == null) return '—';
    if (widget.overallMode) {
      final r = (v * 10).round() / 10;
      return r == r.roundToDouble() ? r.round().toString() : r.toString();
    }
    return formatMoney(v, widget.userCurrency);
  }

  String _fmtBucket(double? v, String prefix) {
    if (v == null) return '—';
    return '$prefix ${_fmtVal(v)}';
  }

  Widget _legendRow(ThemeData theme, int colorIndex, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: kHeatmapColors[colorIndex],
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }

  void _showPointSheet(HeatmapPoint p) {
    final l10n = AppLocalizations.of(context);
    final valueLabel = widget.overallMode
        ? '${l10n.comparePriceIndexCaption}: ${p.priceIndex ?? '—'}'
        : '${formatMoney(p.price, widget.userCurrency)} / ${l10n.compareTrendUnit}';
    showAppBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.name,
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(valueLabel, style: Theme.of(ctx).textTheme.bodyLarge),
              if (p.sampleCount > 0)
                Text('${p.sampleCount} ${l10n.compareSampleCountUnit}',
                    style: Theme.of(ctx).textTheme.bodySmall),
              if (p.isStale)
                Text(l10n.compareStaleHint,
                    style: Theme.of(ctx)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Theme.of(ctx).colorScheme.outline)),
            ],
          ),
        ),
      ),
    );
  }
}
