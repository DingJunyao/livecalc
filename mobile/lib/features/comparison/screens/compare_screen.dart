// compare_screen.dart — 物价对比（/compare）。
// 概览：地区摘要卡 + 物价指数条形 + 篮子均价趋势（多地区叠加）。
// 原料·商品：实体多选 + 各地区比价矩阵。
// 交互参照「按商家」对比模式：地区选择用底部弹层多选（勾选 2-6 个）。

import 'package:flutter/material.dart';

import '../../../core/layout/shell_app_bar.dart';
import '../../../core/layout/shell_chrome.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/providers/calc_context_provider.dart'
    show displayCurrencyProvider;
import '../../../shared/widgets/adaptive_tab_bar.dart';
import '../../../shared/widgets/app_bottom_sheet.dart' show showAppBottomSheet, sheetListMaxHeight;
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/calc_context_menu_button.dart';
import '../../recipes/repositories/recipe_repository.dart';
import '../../recipes/widgets/cost_trend_chart.dart';
import '../../prices/utils/price_trend.dart' show PriceMerchantSeries;
import '../providers/comparison_provider.dart';
import '../repositories/comparison_repository.dart';
import '../widgets/heatmap_canvas.dart';
import '../widgets/region_price_matrix.dart';

final ComparisonRepository _heatmapRepo = ComparisonRepository();

const int _maxRegions = 6;

/// 数字序列（前向填充、结束于今天）→ 图表日点。
List<CostHistoryPoint> _trendToPoints(List<double> trend) {
  if (trend.isEmpty) return const [];
  final today = DateTime.now();
  String dayKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  return [
    for (var i = 0; i < trend.length; i++)
      CostHistoryPoint(
        date: dayKey(today.subtract(Duration(days: trend.length - 1 - i))),
        minCost: trend[i],
        maxCost: trend[i],
        avgCost: trend[i],
      ),
  ];
}

class CompareScreen extends ConsumerStatefulWidget {
  const CompareScreen({super.key});

  @override
  ConsumerState<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends ConsumerState<CompareScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(comparisonProvider.notifier);
      notifier.loadCandidates();
      notifier.loadPlanOptions();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openRegionPicker() async {
    final state = ref.read(comparisonProvider);
    final scopes = await ref.read(comparisonProvider.notifier).loadCalcScopes();
    if (!mounted) return;
    final picked = await showAppBottomSheet<List<int>>(
      context: context,
      builder: (ctx) => _RegionPickerSheet(
        candidates: state.candidates,
        selected: state.selectedRegionIds,
        maxRegions: _maxRegions,
        scopes: scopes,
      ),
    );
    if (picked == null || !mounted) return;
    await ref.read(comparisonProvider.notifier).selectRegions(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(comparisonProvider);

    final rail = context.shellRailMode;
    if (rail) {
      context.publishShellActions(actions: [
        ShellAction(
          icon: Icons.map_outlined,
          label: l10n.compareRegions,
          onPressed: _openRegionPicker,
        ),
        ShellAction.custom(
          child: const CalcContextMenuButton(),
          label: l10n.calcContextTooltip,
        ),
      ]);
    }

    return Scaffold(
      appBar: ShellAppBar(
        // 宽底栏下一级目的地（Duo 展开竖屏 / 折叠横屏）不需要返回键。
        leading: context.shellTabRoot ? null : const AppBackButton(),
        title: Text(l10n.compareTitle),
        actions: [
          IconButton(
            tooltip: l10n.compareRegions,
            icon: Badge(
              isLabelVisible: state.selectedRegionIds.isNotEmpty,
              label: Text('${state.selectedRegionIds.length}'),
              child: const Icon(Icons.map_outlined),
            ),
            onPressed: _openRegionPicker,
          ),
          const CalcContextMenuButton(),
        ],
        // 宽屏标签等分整行（右侧不留空白），窄屏按内容排、可滚动。
        bottom: AdaptiveTabBar(
          controller: _tabController,
          tabs: [
            Tab(text: l10n.compareTabOverview),
            Tab(text: l10n.compareTabPrices),
            Tab(text: l10n.compareTabRecipes),
            Tab(text: l10n.compareTabHeatmap),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        // 禁用横滑切换：热力图 tab 的地图手势（单指拖动 / 双指缩放）会被
        // TabBarView 的横向拖拽识别器抢走，表现为地图拖不动、缩不了放。
        // 与 web 端 v-tabs 一致，仅点击切换。
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _OverviewTab(
              state: state,
              onPickRegions: _openRegionPicker,
              maxRegions: _maxRegions),
          _PricesTab(state: state, maxRegions: _maxRegions),
          const _RecipesTab(),
          const _HeatmapTab(),
        ],
      ),
    );
  }
}

// ============ 概览 ============

class _OverviewTab extends ConsumerWidget {
  final ComparisonState state;
  final Future<void> Function() onPickRegions;
  final int maxRegions;

  const _OverviewTab({
    required this.state,
    required this.onPickRegions,
    required this.maxRegions,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    if (state.selectedRegionIds.length < 2) {
      return RefreshIndicator(
        onRefresh: () => ref.read(comparisonProvider.notifier).loadCandidates(),
        child: ListView(
          children: [
            const SizedBox(height: 48),
            Icon(Icons.map_outlined,
                size: 48, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                l10n.compareNeedTwoRegions,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: FilledButton.icon(
                onPressed: onPickRegions,
                icon: const Icon(Icons.add),
                label: Text(l10n.compareRegions),
              ),
            ),
          ],
        ),
      );
    }

    final summary = state.summary;
    return RefreshIndicator(
      onRefresh: () => ref.read(comparisonProvider.notifier).loadSummary(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // 已选地区 chips（点击重新打开弹层）
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final rid in state.selectedRegionIds)
                  Chip(
                    label: Text(_regionName(state, rid),
                        style: theme.textTheme.labelMedium),
                    visualDensity: VisualDensity.compact,
                  ),
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.add, size: 16),
                  label: Text(l10n.compareRegions,
                      style: theme.textTheme.labelMedium),
                  onPressed: onPickRegions,
                ),
              ],
            ),
          ),
          // 首次加载（还没有旧数据）才整块显示 spinner。
          // 切换时间口径/下拉刷新时保留现有内容：否则图表被卸载重建，
          // 区间下拉会跳回默认值、列表滚动位也会重置（用户看到「页面被重置」）。
          // 概览请求失败要显式提示：否则切换时间口径失败时界面毫无反应
          if (state.summaryError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline,
                      size: 16, color: theme.colorScheme.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      state.summaryError!,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.error),
                    ),
                  ),
                ],
              ),
            ),
          if (state.loadingSummary && summary == null)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (summary == null)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                  child: Text(l10n.compareNoBasketData,
                      style: theme.textTheme.bodyMedium)),
            )
          else ...[
            const SizedBox(height: 8),
            // 地区摘要卡（横向滚动；最低指数高亮）
            SizedBox(
              height: 132,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: summary.regions.length,
                itemBuilder: (ctx, i) {
                  final r = summary.regions[i];
                  final lowest = _isLowestIndex(summary, r);
                  return Container(
                    width: 168,
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: lowest
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                r.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            if (lowest)
                              Text(
                                l10n.compareLowestIndex,
                                style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.primary),
                              ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          r.priceIndex == null ? '—' : _fmtIndex(r.priceIndex!),
                          style: theme.textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          l10n.comparePriceIndexCaption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant),
                        ),
                        const Spacer(),
                        Text(
                          '${l10n.compareRecordCount(r.recordCount)} · ${l10n.compareEntityCount(r.entityCount)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            // 物价指数条形对比（基准地区=100）
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Card(
                elevation: 0,
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.comparePriceIndexTitle(
                            _regionName(state, summary.baseRegionId)),
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      ..._buildIndexBars(summary, theme, l10n),
                      const SizedBox(height: 6),
                      Text(
                        l10n.compareBasketNote(summary.basketSize),
                        style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // 篮子均价趋势（多地区叠加；参照「按商家」对比模式）
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Card(
                elevation: 0,
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: CostTrendChart(
                    points: _trendToPoints(_baseTrend(summary)),
                    unit: l10n.compareTrendUnitJin,
                    userCurrency: summary.currency,
                    title: l10n.compareBasketTrendTitle,
                    // 悬浮提示金额后带「 / 斤」，与 web 一致（CNY / 斤）
                    unitSuffixInTooltip: true,
                    merchantSeries: [
                      for (final r in summary.regions)
                        PriceMerchantSeries(
                          merchantId: r.regionId,
                          name: r.displayName,
                          points: _trendToPoints(r.trend),
                          recordDays: const {},
                        ),
                    ],
                    compareLabel: l10n.compareByRegion,
                    compareSuffixBuilder: (n) => l10n.compareRegionsSuffix(n),
                    initialCompareMode: true,
                    recordDays: const {},
                    // 地区一律跟随页面顶部已选地区：不显示图内的「综合/按地区」
                    // 切换与地区多选（用户定调：不要另外加地区筛选）
                    showSeriesSelector: false,
                    // 重取期间保留旧图 + 顶部细进度条，不整块替换（避免图表
                    // 卸载重建导致下拉回跳、滚动位重置）
                    loading: state.loadingSummary,
                    initialRangeDays: state.summaryDays,
                    // 区间下拉 → 重取概览（/summary 的 days 口径）。
                    // year/all 收敛到 365：后端取数窗口本就是一年。
                    onRangeChange: (days) => ref
                        .read(comparisonProvider.notifier)
                        .setSummaryDays(days),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _regionName(ComparisonState state, int rid) {
    for (final r in state.summary?.regions ?? const <RegionSummary>[]) {
      if (r.regionId == rid) return r.displayName;
    }
    for (final c in state.candidates) {
      if (c.regionId == rid) return c.displayName;
    }
    // 负数 = 自定义计算范围项（摘要未就绪时用范围名兜底）
    if (rid < 0) {
      for (final s in state.calcScopes) {
        if (-s.id == rid) return s.name;
      }
    }
    return '#$rid';
  }

  List<double> _baseTrend(ComparisonSummary summary) {
    for (final r in summary.regions) {
      if (r.regionId == summary.baseRegionId) return r.trend;
    }
    return summary.regions.isEmpty ? const [] : summary.regions.first.trend;
  }

  bool _isLowestIndex(ComparisonSummary summary, RegionSummary r) {
    final values =
        summary.regions.map((x) => x.priceIndex).whereType<double>().toList();
    if (values.length < 2 || r.priceIndex == null) return false;
    return r.priceIndex! <= values.reduce((a, b) => a < b ? a : b);
  }

  String _fmtIndex(double v) {
    final rounded = (v * 10).round() / 10;
    return rounded == rounded.roundToDouble()
        ? rounded.round().toString()
        : rounded.toString();
  }

  List<Widget> _buildIndexBars(
      ComparisonSummary summary, ThemeData theme, AppLocalizations l10n) {
    final items = [...summary.regions]
      ..sort((a, b) => (b.priceIndex ?? 0).compareTo(a.priceIndex ?? 0));
    final maxVal =
        items.map((r) => r.priceIndex ?? 0).reduce((a, b) => a > b ? a : b);
    if (maxVal <= 0) return const [];
    return [
      for (final r in items)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              SizedBox(
                width: 88,
                child: Text(
                  r.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Stack(
                  children: [
                    Container(
                      height: 14,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: (r.priceIndex ?? 0) / maxVal < 0.02
                          ? 0.02
                          : (r.priceIndex ?? 0) / maxVal,
                      child: Container(
                        height: 14,
                        decoration: BoxDecoration(
                          color: r.regionId == summary.baseRegionId
                              ? theme.colorScheme.primary
                              : theme.colorScheme.secondary,
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 52,
                child: Text(
                  r.priceIndex == null ? '—' : _fmtIndex(r.priceIndex!),
                  textAlign: TextAlign.end,
                  style: theme.textTheme.labelMedium,
                ),
              ),
            ],
          ),
        ),
    ];
  }
}

// ============ 地区选择弹层 ============

class _RegionPickerSheet extends StatefulWidget {
  final List<RegionCandidate> candidates;
  final List<int> selected;
  final int maxRegions;
  final List<CalcScopeOption> scopes;

  const _RegionPickerSheet({
    required this.candidates,
    required this.selected,
    required this.maxRegions,
    this.scopes = const [],
  });

  @override
  State<_RegionPickerSheet> createState() => _RegionPickerSheetState();
}

class _RegionPickerSheetState extends State<_RegionPickerSheet> {
  late final Set<int> _temp;
  String _keyword = '';

  @override
  void initState() {
    super.initState();
    _temp = Set<int>.from(widget.selected);
  }

  /// 已加入的范围项（负数 id）。
  List<int> get _selectedScopeIds => _temp.where((v) => v < 0).toList();

  String _scopeName(int scopeId) {
    for (final s in widget.scopes) {
      if (s.id == scopeId) return s.name;
    }
    return '#$scopeId';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final filtered = widget.candidates
        .where((c) =>
            _keyword.isEmpty ||
            c.displayName.contains(_keyword) ||
            c.name.contains(_keyword))
        .toList();
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(l10n.compareRegions),
            subtitle: Text(
              '${_temp.length}/${widget.maxRegions}',
              style: theme.textTheme.labelSmall,
            ),
            trailing: TextButton(
              onPressed: _temp.length >= 2
                  ? () => Navigator.pop(context, _temp.toList())
                  : null,
              child: Text(l10n.commonDone),
            ),
          ),
          // 自定义计算范围：作为一个整体对比列加入（存负数 -(scope.id)，不拆成单个地区）
          if (widget.scopes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.compareAddScopeItem,
                      style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final scope in widget.scopes)
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          avatar:
                              const Icon(Icons.playlist_add_check, size: 16),
                          label: Text(scope.name,
                              style: theme.textTheme.labelMedium),
                          onPressed: _temp.contains(-scope.id) ||
                                  _temp.length >= widget.maxRegions
                              ? null
                              : () => setState(() => _temp.add(-scope.id)),
                        ),
                    ],
                  ),
                  // 已加入的范围项（负数 → 范围名），可整体移除
                  if (_selectedScopeIds.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final sid in _selectedScopeIds)
                            InputChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(_scopeName(-sid),
                                  style: theme.textTheme.labelMedium),
                              onDeleted: () =>
                                  setState(() => _temp.remove(sid)),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.compareSearchEntityHint,
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _keyword = v.trim()),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: sheetListMaxHeight(context)),
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (ctx, i) {
                final c = filtered[i];
                final checked = _temp.contains(c.regionId);
                final disabled = !checked && _temp.length >= widget.maxRegions;
                return CheckboxListTile(
                  value: checked,
                  secondary: Text(
                    '${c.recordCount}',
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  title: Text(c.displayName),
                  subtitle: Text(
                    '${c.merchantCount} · ${c.recordCount}',
                    style: theme.textTheme.labelSmall,
                  ),
                  onChanged: disabled
                      ? null
                      : (v) {
                          setState(() {
                            if (v == true) {
                              _temp.add(c.regionId);
                            } else {
                              _temp.remove(c.regionId);
                            }
                          });
                        },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ============ 原料·商品 ============

class _PricesTab extends ConsumerStatefulWidget {
  final ComparisonState state;
  final int maxRegions;

  const _PricesTab({required this.state, required this.maxRegions});

  @override
  ConsumerState<_PricesTab> createState() => _PricesTabState();
}

class _PricesTabState extends ConsumerState<_PricesTab> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final notifier = ref.read(comparisonProvider.notifier);
    final state = widget.state;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Row(
            children: [
              const Spacer(),
              Text(
                '${state.selectedEntityIds.length} ${l10n.compareSelectedCount}',
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(width: 8),
              // 原料与商品分开添加（chips 带类型前缀，不会混淆）
              OutlinedButton.icon(
                onPressed: state.selectedRegionIds.length < 2
                    ? null
                    : () => _openEntityPicker('ingredient'),
                icon: const Icon(Icons.add, size: 16),
                label: Text(l10n.compareEntityTypeIngredient,
                    style: theme.textTheme.labelMedium),
              ),
              const SizedBox(width: 6),
              OutlinedButton.icon(
                onPressed: state.selectedRegionIds.length < 2
                    ? null
                    : () => _openEntityPicker('product'),
                icon: const Icon(Icons.add, size: 16),
                label: Text(l10n.compareEntityTypeProduct,
                    style: theme.textTheme.labelMedium),
              ),
            ],
          ),
        ),
        if (state.selectedEntityIds.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final eid in state.selectedEntityIds)
                  InputChip(
                    label: Text(
                      '${state.selectedEntityTypes[eid] == 'product' ? l10n.compareEntityTypeProduct : l10n.compareEntityTypeIngredient}：${_entityName(state, eid)}',
                      style: theme.textTheme.labelMedium,
                    ),
                    visualDensity: VisualDensity.compact,
                    onDeleted: () => notifier.removeEntity(eid),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        RegionPriceMatrix(
          columns: [
            for (final r in state.summary?.regions ?? const <RegionSummary>[])
              RegionMatrixColumn(regionId: r.regionId, label: r.displayName),
          ],
          rows: [
            for (final part in state.entityPriceParts) ...(part.entities),
          ],
          loading: state.loadingEntityPrices,
          emptyText: state.selectedEntityIds.isEmpty
              ? l10n.compareNoMatrixData
              : (state.selectedRegionIds.length < 2
                  ? l10n.compareNeedTwoRegions
                  : l10n.compareNoRegionData),
          unassignedNote: l10n.compareUnassignedNote,
        ),
      ],
    );
  }

  String _entityName(ComparisonState state, int eid) {
    for (final part in state.entityPriceParts) {
      for (final row in part.entities) {
        if (row.entityId == eid) return row.name;
      }
    }
    for (final o in state.entityOptions) {
      if (o.id == eid) return o.name;
    }
    return '#$eid';
  }

  Future<void> _openEntityPicker(String entityType) async {
    final notifier = ref.read(comparisonProvider.notifier);
    final state = ref.read(comparisonProvider);
    // 先按该类型拉默认选项（弹层内搜索继续走该类型）
    await notifier.searchEntities(entityType: entityType);
    if (!mounted) return;
    final options = ref.read(comparisonProvider).entityOptions;
    final picked = await showAppBottomSheet<List<int>>(
      context: context,
      builder: (ctx) => _EntityPickerSheet(
        entityType: entityType,
        selected: state.selectedEntityIds,
        options: options,
      ),
    );
    if (picked == null || !mounted) return;
    // 同步全量选择（弹层里可勾可取消；toggleEntity 记录类型）
    for (final id in state.selectedEntityIds) {
      if (!picked.contains(id) && state.selectedEntityTypes[id] == entityType) {
        notifier.removeEntity(id);
      }
    }
    for (final id in picked) {
      if (!state.selectedEntityIds.contains(id)) {
        notifier.toggleEntity(id, type: entityType);
      }
    }
  }
}

class _EntityPickerSheet extends ConsumerStatefulWidget {
  final String entityType;
  final List<int> selected;
  final List<EntityOption> options;

  const _EntityPickerSheet({
    required this.entityType,
    required this.selected,
    required this.options,
  });

  @override
  ConsumerState<_EntityPickerSheet> createState() => _EntityPickerSheetState();
}

class _EntityPickerSheetState extends ConsumerState<_EntityPickerSheet> {
  late final Set<int> _temp;
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _temp = Set<int>.from(widget.selected);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(comparisonProvider.notifier).searchEntities();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = ref.watch(comparisonProvider);
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(l10n.compareSelectEntities),
            subtitle:
                Text('${_temp.length}', style: theme.textTheme.labelSmall),
            trailing: TextButton(
              onPressed: () => Navigator.pop(context, _temp.toList()),
              child: Text(l10n.commonDone),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.compareSearchEntityHint,
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) => ref
                  .read(comparisonProvider.notifier)
                  .searchEntities(keyword: v.trim()),
            ),
          ),
          if (state.searching)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: sheetListMaxHeight(context)),
              child: ListView.builder(
                itemCount: state.entityOptions.length,
                itemBuilder: (ctx, i) {
                  final o = state.entityOptions[i];
                  return CheckboxListTile(
                    value: _temp.contains(o.id),
                    title: Text(o.name),
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _temp.add(o.id);
                        } else {
                          _temp.remove(o.id);
                        }
                      });
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

// ============ 菜谱·试算（二期） ============

/// 原始行 → RegionPriceMatrix 的 EntityPriceRow（cells 取 cost；无数据格为 null）。
EntityPriceRow _rowToEntity(Map<String, dynamic> row, String costKey) {
  final regionsRaw = (row['regions'] as Map?) ?? const {};
  final regions = <String, EntityRegionPrice?>{};
  regionsRaw.forEach((key, value) {
    if (value == null) {
      regions[key.toString()] = null;
      return;
    }
    final m = value as Map;
    final dynamic cost = m[costKey];
    regions[key.toString()] = EntityRegionPrice(
      price: cost == null ? null : _toDouble(cost),
      isStale: false,
      daysSinceRecord: null,
      participantCount: 0,
      unit: null,
      trend: const [],
    );
  });
  return EntityPriceRow(
    entityId: ((row['recipe_id'] ?? row['plan_id']) as num?)?.toInt() ?? 0,
    name: (row['name'] as String?) ?? '',
    unit: null,
    regions: regions,
  );
}

double _toDouble(dynamic v, {double fallback = 0}) {
  if (v == null) return fallback;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? fallback;
}

class _RecipesTab extends ConsumerStatefulWidget {
  const _RecipesTab();

  @override
  ConsumerState<_RecipesTab> createState() => _RecipesTabState();
}

class _RecipesTabState extends ConsumerState<_RecipesTab> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final notifier = ref.read(comparisonProvider.notifier);
    final state = ref.watch(comparisonProvider);
    final userCurrency = ref.watch(displayCurrencyProvider);

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // ---- 菜谱 ----
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Row(
            children: [
              Text(l10n.compareRecipesSection,
                  style: theme.textTheme.titleSmall),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: state.selectedRegionIds.length < 2
                    ? null
                    : _openRecipePicker,
                icon: const Icon(Icons.add, size: 16),
                label: Text(l10n.compareSelectRecipes,
                    style: theme.textTheme.labelMedium),
              ),
            ],
          ),
        ),
        if (state.selectedRecipeIds.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final rid in state.selectedRecipeIds)
                  InputChip(
                    label: Text(_recipeName(state, rid),
                        style: theme.textTheme.labelMedium),
                    visualDensity: VisualDensity.compact,
                    onDeleted: () => notifier.toggleRecipe(rid),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        RegionPriceMatrix(
          columns: [
            for (final r in state.summary?.regions ?? const <RegionSummary>[])
              RegionMatrixColumn(regionId: r.regionId, label: r.displayName),
          ],
          rows: [
            for (final row in state.recipeRows) _rowToEntity(row, 'total_cost'),
          ],
          loading: state.loadingRecipes,
          emptyText: state.selectedRecipeIds.isEmpty
              ? l10n.compareNoMatrixData
              : (state.selectedRegionIds.length < 2
                  ? l10n.compareNeedTwoRegions
                  : l10n.compareNoRegionData),
          unassignedNote: l10n.compareUnassignedNote,
          userCurrency: userCurrency,
        ),

        const Divider(height: 32),

        // ---- 试算 ----
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Text(l10n.comparePlansSection, style: theme.textTheme.titleSmall),
              const Spacer(),
              OutlinedButton.icon(
                onPressed:
                    state.selectedRegionIds.length < 2 ? null : _openPlanPicker,
                icon: const Icon(Icons.add, size: 16),
                label: Text(l10n.compareSelectPlans,
                    style: theme.textTheme.labelMedium),
              ),
            ],
          ),
        ),
        if (state.selectedPlanIds.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final pid in state.selectedPlanIds)
                  InputChip(
                    label: Text(_planName(state, pid),
                        style: theme.textTheme.labelMedium),
                    visualDensity: VisualDensity.compact,
                    onDeleted: () => notifier.togglePlan(pid),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        RegionPriceMatrix(
          columns: [
            for (final r in state.summary?.regions ?? const <RegionSummary>[])
              RegionMatrixColumn(regionId: r.regionId, label: r.displayName),
          ],
          rows: [
            for (final row in state.planRows) _rowToEntity(row, 'cost'),
          ],
          loading: state.loadingPlans,
          emptyText: state.selectedPlanIds.isEmpty
              ? l10n.compareNoMatrixData
              : (state.selectedRegionIds.length < 2
                  ? l10n.compareNeedTwoRegions
                  : l10n.compareNoRegionData),
          unassignedNote: l10n.compareUnassignedNote,
          userCurrency: userCurrency,
        ),
      ],
    );
  }

  String _recipeName(ComparisonState state, int rid) {
    for (final o in state.recipeOptions) {
      if (o.id == rid) return o.name;
    }
    for (final row in state.recipeRows) {
      if ((row['recipe_id'] as num?)?.toInt() == rid)
        return (row['name'] as String?) ?? '#$rid';
    }
    return '#$rid';
  }

  String _planName(ComparisonState state, int pid) {
    for (final o in state.planOptions) {
      if (o.id == pid) return o.name;
    }
    for (final row in state.planRows) {
      if ((row['plan_id'] as num?)?.toInt() == pid)
        return (row['name'] as String?) ?? '#$pid';
    }
    return '#$pid';
  }

  Future<void> _openRecipePicker() async {
    final state = ref.read(comparisonProvider);
    final picked = await showAppBottomSheet<List<int>>(
      context: context,
      builder: (ctx) => _SimpleSearchPickerSheet(
        title: AppLocalizations.of(ctx).compareSelectRecipes,
        options: state.recipeOptions,
        selected: state.selectedRecipeIds,
        // 搜索回调返回结果列表，弹层内部 setState 更新（弹层拿不到外层 provider 重建）
        onSearch: (kw) async {
          await ref
              .read(comparisonProvider.notifier)
              .searchRecipes(keyword: kw);
          final st = ref.read(comparisonProvider);
          return st.recipeOptions;
        },
      ),
    );
    if (picked == null || !mounted) return;
    final notifier = ref.read(comparisonProvider.notifier);
    for (final id in state.selectedRecipeIds) {
      if (!picked.contains(id)) notifier.toggleRecipe(id);
    }
    for (final id in picked) {
      if (!state.selectedRecipeIds.contains(id)) notifier.toggleRecipe(id);
    }
  }

  Future<void> _openPlanPicker() async {
    final state = ref.read(comparisonProvider);
    if (state.planOptions.isEmpty) {
      await ref.read(comparisonProvider.notifier).loadPlanOptions();
    }
    if (!mounted) return;
    final picked = await showAppBottomSheet<List<int>>(
      context: context,
      builder: (ctx) {
        final fresh = ref.read(comparisonProvider).planOptions;
        return _SimpleSearchPickerSheet(
          title: AppLocalizations.of(ctx).compareSelectPlans,
          options: fresh,
          selected: state.selectedPlanIds,
          onSearch: null,
        );
      },
    );
    if (picked == null || !mounted) return;
    final notifier = ref.read(comparisonProvider.notifier);
    for (final id in state.selectedPlanIds) {
      if (!picked.contains(id)) notifier.togglePlan(id);
    }
    for (final id in picked) {
      if (!state.selectedPlanIds.contains(id)) notifier.togglePlan(id);
    }
  }
}

/// 通用「搜索 + 多选」底部弹层（菜谱/方案共用）。
/// options 为初始快照；onSearch 返回搜索结果列表，弹层内部 setState 更新
///（showModalBottomSheet 是独立 route，外层 provider 重建不会刷新它）。
class _SimpleSearchPickerSheet extends StatefulWidget {
  final String title;
  final List<EntityOption> options;
  final List<int> selected;
  final Future<List<EntityOption>> Function(String keyword)? onSearch;

  const _SimpleSearchPickerSheet({
    required this.title,
    required this.options,
    required this.selected,
    this.onSearch,
  });

  @override
  State<_SimpleSearchPickerSheet> createState() =>
      _SimpleSearchPickerSheetState();
}

class _SimpleSearchPickerSheetState extends State<_SimpleSearchPickerSheet> {
  late final Set<int> _temp;
  late List<EntityOption> _options;
  bool _searching = false;
  String _keyword = '';
  int _seq = 0; // 慢响应不得覆盖新搜索结果

  @override
  void initState() {
    super.initState();
    _temp = Set<int>.from(widget.selected);
    _options = widget.options;
    // 初始选项为空且可搜索时先拉一次（与外层打开时序竞态兜底）
    if (_options.isEmpty && widget.onSearch != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _runSearch(''));
    }
  }

  Future<void> _runSearch(String keyword) async {
    final search = widget.onSearch;
    if (search == null) return;
    final seq = ++_seq;
    setState(() => _searching = true);
    try {
      final result = await search(keyword);
      if (seq == _seq && mounted)
        setState(() {
          _options = result;
          _searching = false;
        });
    } catch (_) {
      if (seq == _seq && mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _options
        .where((o) => _keyword.isEmpty || o.name.contains(_keyword))
        .toList();
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(widget.title),
            subtitle:
                Text('${_temp.length}', style: theme.textTheme.labelSmall),
            trailing: TextButton(
              onPressed: () => Navigator.pop(context, _temp.toList()),
              child: Text(AppLocalizations.of(context).commonDone),
            ),
          ),
          if (widget.onSearch != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                decoration: const InputDecoration(
                  isDense: true,
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) {
                  setState(() => _keyword = v.trim());
                  _runSearch(v.trim());
                },
              ),
            ),
          if (_searching)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: sheetListMaxHeight(context)),
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (ctx, i) {
                  final o = filtered[i];
                  return CheckboxListTile(
                    value: _temp.contains(o.id),
                    title: Text(o.name),
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _temp.add(o.id);
                        } else {
                          _temp.remove(o.id);
                        }
                      });
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

// ============ 热力图（三期） ============

class _HeatmapTab extends ConsumerStatefulWidget {
  const _HeatmapTab();

  @override
  ConsumerState<_HeatmapTab> createState() => _HeatmapTabState();
}

class _HeatmapTabState extends ConsumerState<_HeatmapTab> {
  String _mode = 'item'; // 'item' | 'overall'
  String _entityType = 'ingredient';
  EntityOption? _selectedEntity;
  List<HeatmapPoint> _points = const [];
  HeatmapBuckets? _buckets;
  bool _loading = false;
  String? _error;
  int _seq = 0;
  String _lastRegionSignature = '';
  bool _initialLoaded = false;

  Future<void> _load() async {
    final state = ref.read(comparisonProvider);
    final rids = state.selectedRegionIds;
    if (rids.isEmpty) return;
    if (_mode == 'item' && _selectedEntity == null) {
      setState(() {
        _points = const [];
        _buckets = null;
      });
      return;
    }
    final seq = ++_seq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _heatmapRepo.getHeatmap(
        mode: _mode,
        regionIds: rids,
        entityType: _entityType,
        entityId: _selectedEntity?.id,
      );
      final points = ((data['items'] as List?) ?? const [])
          .map((e) => HeatmapPoint.fromJson(e as Map<String, dynamic>))
          .toList();
      final rawBuckets = (data['buckets'] as Map?) ?? const {};
      final buckets = HeatmapBuckets.fromJson(
          rawBuckets.map((k, v) => MapEntry(k.toString(), v)));
      if (seq == _seq && mounted) {
        setState(() {
          _points = points;
          _buckets = buckets;
          _loading = false;
        });
      }
    } catch (e) {
      if (seq == _seq && mounted) {
        setState(() {
          _points = const [];
          _buckets = null;
          _loading = false;
          _error = '$e';
        });
      }
    }
  }

  Future<List<EntityOption>> _searchEntities(String keyword) async {
    try {
      // 结果直接返回给弹层（弹层内部 setState 刷新，不走 provider）
      return await _heatmapRepo.searchEntities(
          entityType: _entityType, keyword: keyword);
    } catch (_) {
      return const [];
    }
  }

  Future<void> _openEntityPicker() async {
    final initial = await _searchEntities('');
    if (!mounted) return;
    final picked = await showAppBottomSheet<EntityOption>(
      context: context,
      builder: (ctx) => _EntityOptionPickerSheet(
        initialOptions: initial,
        onSearch: (kw) => _searchEntities(kw),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedEntity = picked);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = ref.watch(comparisonProvider);
    final userCurrency = ref.watch(displayCurrencyProvider);

    // 地区变化（或首次进入 tab 地区已就绪）时重拉；overall 模式无需选实体
    final regionSignature = state.selectedRegionIds.join(',');
    if (regionSignature.isNotEmpty && regionSignature != _lastRegionSignature) {
      _lastRegionSignature = regionSignature;
      if (_mode == 'overall' || _selectedEntity != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _load();
        });
      }
    } else if (!_initialLoaded && regionSignature.isNotEmpty) {
      _initialLoaded = true;
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // 模式切换：下拉（与趋势图模式切换同形态，窄屏不溢出）
              DropdownButton<String>(
                value: _mode,
                isDense: true,
                underline: const SizedBox.shrink(),
                items: [
                  DropdownMenuItem(
                      value: 'item', child: Text(l10n.compareHeatmapModeItem)),
                  DropdownMenuItem(
                      value: 'overall',
                      child: Text(l10n.compareHeatmapModeOverall)),
                ],
                onChanged: (v) {
                  if (v == null || v == _mode) return;
                  setState(() {
                    _mode = v;
                    _points = const [];
                    _buckets = null;
                    _error = null;
                  });
                  _load();
                },
              ),
              if (_mode == 'item') ...[
                DropdownButton<String>(
                  value: _entityType,
                  isDense: true,
                  underline: const SizedBox.shrink(),
                  items: [
                    DropdownMenuItem(
                        value: 'ingredient',
                        child: Text(l10n.compareEntityTypeIngredient)),
                    DropdownMenuItem(
                        value: 'product',
                        child: Text(l10n.compareEntityTypeProduct)),
                  ],
                  onChanged: (v) {
                    if (v == null || v == _entityType) return;
                    setState(() {
                      _entityType = v;
                      _selectedEntity = null;
                      _points = const [];
                      _buckets = null;
                      _error = null;
                    });
                  },
                ),
                OutlinedButton.icon(
                  onPressed: _openEntityPicker,
                  icon: const Icon(Icons.add, size: 16),
                  label: Text(
                    _selectedEntity?.name ?? l10n.compareHeatmapPickEntity,
                    style: theme.textTheme.labelMedium,
                  ),
                ),
              ] else
                Text(
                  l10n.compareHeatmapOverallNote,
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: HeatmapCanvas(
            points: _points,
            buckets: _buckets,
            loading: _loading,
            overallMode: _mode == 'overall',
            userCurrency: userCurrency,
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(_error!,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.error)),
          ),
      ],
    );
  }
}

/// 单品选择弹层（搜索 + 单选）。onSearch 返回结果列表，弹层内部更新。
class _EntityOptionPickerSheet extends StatefulWidget {
  final List<EntityOption> initialOptions;
  final Future<List<EntityOption>> Function(String keyword)? onSearch;

  const _EntityOptionPickerSheet({required this.initialOptions, this.onSearch});

  @override
  State<_EntityOptionPickerSheet> createState() =>
      _EntityOptionPickerSheetState();
}

class _EntityOptionPickerSheetState extends State<_EntityOptionPickerSheet> {
  late List<EntityOption> _options;
  bool _searching = false;
  String _keyword = '';
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _options = widget.initialOptions;
    if (_options.isEmpty && widget.onSearch != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _runSearch(''));
    }
  }

  Future<void> _runSearch(String keyword) async {
    final search = widget.onSearch;
    if (search == null) return;
    final seq = ++_seq;
    setState(() => _searching = true);
    try {
      final result = await search(keyword);
      if (seq == _seq && mounted)
        setState(() {
          _options = result;
          _searching = false;
        });
    } catch (_) {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _options
        .where((o) => _keyword.isEmpty || o.name.contains(_keyword))
        .toList();
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                isDense: true,
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) {
                setState(() => _keyword = v.trim());
                _runSearch(v.trim());
              },
            ),
          ),
          if (_searching)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: sheetListMaxHeight(context)),
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (ctx, i) {
                  final o = filtered[i];
                  return ListTile(
                    title: Text(o.name),
                    onTap: () => Navigator.pop(ctx, o),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
