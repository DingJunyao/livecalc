import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../models/nutrition_label_scan.dart';
import '../repositories/nutrition_label_scan_repository.dart';

/// 取图缝（测试注入）：默认走 image_picker 拍照/选图 + image_cropper 框选。
typedef ScanImageLoader = Future<Uint8List?> Function(
  BuildContext context,
  ImageSource source,
);

/// 「拍照识别」入口：可用性查询 + 拍照/选图/框选/上传，结果通过 [onScanned] 交给
/// 营养编辑器预填（只预填不落库）。
///
/// 可用性由 `GET /nutrition/scan-label` 决定：管理员未开放 / AI 未配置时整个不渲染；
/// 今日次数用完时保留入口但禁用并提示（与 web `NutritionLabelScanButton.vue` 同口径）。
class NutritionLabelScanButton extends StatefulWidget {
  final NutritionLabelScanRepository? repository;
  final ValueChanged<NutritionLabelScanResult> onScanned;

  /// 测试注入：不经过系统的取图/裁剪流程。
  final ScanImageLoader? imageLoader;

  const NutritionLabelScanButton({
    super.key,
    required this.onScanned,
    this.repository,
    this.imageLoader,
  });

  @override
  State<NutritionLabelScanButton> createState() =>
      _NutritionLabelScanButtonState();
}

class _NutritionLabelScanButtonState extends State<NutritionLabelScanButton> {
  static const _maxEdge = 1600.0;
  static const _maxWarningsShown = 4;

  late final NutritionLabelScanRepository _repo =
      widget.repository ?? NutritionLabelScanRepository();

  NutritionLabelScanStatus? _status;
  bool _loadingStatus = true;
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadStatus());
  }

  Future<void> _loadStatus() async {
    try {
      final status = await _repo.status();
      if (!mounted) return;
      setState(() {
        _status = status;
        _loadingStatus = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _status = null;
        _loadingStatus = false;
      });
    }
  }

  bool get _visible {
    final status = _status;
    return status != null && (status.available || status.limitReached);
  }

  Future<void> _startFlow() async {
    if (_scanning) return;
    final source = await showAppBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) {
        final l10n = AppLocalizations.of(sheetContext);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    l10n.nutritionScanButton,
                    style: Theme.of(sheetContext).textTheme.titleMedium,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  l10n.nutritionScanPrivacy,
                  style: Theme.of(sheetContext)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Theme.of(sheetContext).colorScheme.outline),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: Text(l10n.nutritionScanTakePhoto),
                onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(l10n.nutritionScanPickImage),
                onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (source == null || !mounted) return;
    await _pickAndScan(source);
  }

  Future<void> _pickAndScan(ImageSource source) async {
    final l10n = AppLocalizations.of(context);
    final Uint8List? bytes = await (widget.imageLoader != null
        ? widget.imageLoader!(context, source)
        : _defaultImageLoader(context, source, l10n));
    if (bytes == null || bytes.isEmpty || !mounted) return;

    setState(() => _scanning = true);
    try {
      final result = await _repo.scan(bytes);
      if (!mounted) return;
      widget.onScanned(result);
      _toast(_notice(l10n, result));
    } on DioException catch (e) {
      if (!mounted) return;
      _toast(_errorMessage(l10n, e));
    } catch (_) {
      if (mounted) _toast(l10n.nutritionScanFailed);
    } finally {
      if (mounted) {
        setState(() => _scanning = false);
        // 刷新「今日剩余次数」（成功会扣一次，识别失败也可能已留痕）
        unawaited(_loadStatus());
      }
    }
  }

  /// 默认取图：拍照/相册（image_picker 直接缩到 1600px 内并转 JPEG）→ 框选（仅
  /// Android/iOS；其他平台原图上传）→ 读取字节。用户取消返回 null。
  Future<Uint8List?> _defaultImageLoader(
    BuildContext context,
    ImageSource source,
    AppLocalizations l10n,
  ) async {
    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: _maxEdge,
        maxHeight: _maxEdge,
        imageQuality: 85,
      );
    } catch (_) {
      if (mounted) _toast(l10n.nutritionScanPickFailed);
      return null;
    }
    if (picked == null) return null;
    // image_cropper 仅 Android/iOS 支持，其他平台跳过框选直接上传
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        final cropped = await ImageCropper().cropImage(
          sourcePath: picked.path,
          maxWidth: _maxEdge.toInt(),
          maxHeight: _maxEdge.toInt(),
          compressFormat: ImageCompressFormat.jpg,
          compressQuality: 88,
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: l10n.nutritionScanCropTitle,
              lockAspectRatio: false,
            ),
            IOSUiSettings(
              title: l10n.nutritionScanCropTitle,
              aspectRatioLockEnabled: false,
            ),
          ],
        );
        if (cropped == null) return null; // 用户取消框选
        final croppedBytes = await XFile(cropped.path).readAsBytes();
        return croppedBytes;
      } catch (_) {
        // 裁剪器不可用（个别机型/权限）→ 退回原图
      }
    }
    try {
      final originalBytes = await picked.readAsBytes();
      return originalBytes;
    } catch (_) {
      if (mounted) _toast(l10n.nutritionScanPickFailed);
      return null;
    }
  }

  String _errorMessage(AppLocalizations l10n, DioException error) {
    final data = error.response?.data;
    if (data is Map && data['detail'] is String && (data['detail'] as String).isNotEmpty) {
      return data['detail'] as String;
    }
    return l10n.nutritionScanFailed;
  }

  String _notice(AppLocalizations l10n, NutritionLabelScanResult result) {
    final parts = <String>[
      l10n.nutritionScanApplied(result.nutrients.length),
    ];
    final productName = result.productName;
    if (productName != null && productName.isNotEmpty) {
      parts.add(l10n.nutritionScanProductNameApplied(productName));
    }
    for (final warning in result.warnings.take(_maxWarningsShown)) {
      final name = warning.name ?? '';
      switch (warning.code) {
        case ScanWarningCode.valueUnreadable:
          parts.add(l10n.nutritionScanWarnValueUnreadable(name));
        case ScanWarningCode.unitUnknown:
          final unit = (warning.unit == null || warning.unit!.isEmpty)
              ? l10n.nutritionScanUnitMissing
              : warning.unit!;
          parts.add(l10n.nutritionScanWarnUnitUnknown(name, unit));
        case ScanWarningCode.duplicate:
          parts.add(l10n.nutritionScanWarnDuplicate(name));
        case ScanWarningCode.bound:
          parts.add(l10n.nutritionScanWarnBound(
            name,
            warning.bound ?? '',
            _formatValue(warning.value),
          ));
        case ScanWarningCode.unreadable:
          parts.add(l10n.nutritionScanWarnUnreadable(name));
        case ScanWarningCode.basisFallback:
          parts.add(l10n.nutritionScanWarnBasisFallback);
      }
    }
    return parts.join('\n');
  }

  static String _formatValue(double? value) {
    if (value == null) return '';
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingStatus || !_visible) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final status = _status!;
    final theme = Theme.of(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        FilledButton.tonalIcon(
          onPressed: _scanning || !status.available ? null : _startFlow,
          icon: _scanning
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.document_scanner_outlined),
          label: Text(_scanning
              ? l10n.nutritionScanRecognizing
              : l10n.nutritionScanButton),
        ),
        if (!status.available)
          Text(
            l10n.nutritionScanLimitReached,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.error),
          )
        else if (status.remaining != null)
          Text(
            l10n.nutritionScanRemaining(status.remaining!),
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.outline),
          ),
      ],
    );
  }
}
