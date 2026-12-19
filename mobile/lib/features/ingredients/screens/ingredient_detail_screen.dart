import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/layout/shell_app_bar.dart';
import '../../../shared/widgets/app_bottom_sheet.dart' show showAppBottomSheet;
import '../../../shared/widgets/mass_jin_note.dart';
import '../../../shared/widgets/detail_two_column.dart';
import '../../../core/layout/shell_chrome.dart';
import '../../../shared/providers/calc_context_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/i18n/app_formatters.dart' hide formatMoney;
import '../../../l10n/app_localizations.dart';
import '../../../shared/models/hierarchy_relation.dart';
import '../../../shared/models/ingredient_recipe.dart';
import '../../../shared/models/merchant_price.dart';
import '../../../shared/models/latest_price.dart';
import '../../../shared/widgets/app_title_tooltip.dart';
import '../../../shared/widgets/error_display.dart';
import '../../../shared/widgets/directional_icons.dart';
import '../../../shared/widgets/entity_units_card.dart';
import '../../../shared/widgets/entity_quantity_links_section.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/merchant_price_list.dart';
import '../../../shared/utils/currency_fmt.dart';
import '../../../shared/widgets/nutrition_card.dart';
import '../../../shared/widgets/pending_change_banner.dart';
import '../../../shared/screens/price_record_edit_screen.dart';
import '../../merchants/providers/merchant_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../comparison/repositories/comparison_repository.dart'
    show RegionCardData;
import '../../comparison/widgets/region_price_card_list.dart';
import '../../prices/models/price_record.dart';
import '../../prices/utils/price_trend.dart' show PriceMerchantSeries;
import '../../prices/screens/price_record_form_screen.dart';
import '../../products/models/product.dart';
import '../../products/screens/product_form_screen.dart' show ProductFormResult;
import '../../recipes/widgets/cost_trend_chart.dart';
import '../models/ingredient.dart';
import '../models/ingredient_category.dart';
import '../repositories/ingredient_repository.dart'
    show
        ExpandedIngredientRelations,
        IngredientHierarchyData,
        IngredientRepository;
import '../widgets/hierarchy_graph.dart';
import 'ingredient_form_screen.dart' show IngredientFormResult;
import 'ingredient_hierarchy_screen.dart';
import '../providers/ingredient_provider.dart';
import '../../../shared/repositories/favorites_repository.dart';

class IngredientDetailScreen extends ConsumerStatefulWidget {
  final int id;
  const IngredientDetailScreen({super.key, required this.id});

  @override
  ConsumerState<IngredientDetailScreen> createState() =>
      _IngredientDetailScreenState();
}

class _IngredientDetailScreenState
    extends ConsumerState<IngredientDetailScreen> {
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      _loadFavorite();
      ref
          .read(ingredientDetailPageProvider(widget.id).notifier)
          .load(initialDays: 30);
      final merchants = ref.read(merchantListProvider);
      if (merchants.items.isEmpty && !merchants.loading) {
        ref.read(merchantListProvider.notifier).load();
      }
    });
  }

  Future<void> _loadFavorite() async {
    try {
      final ids = await FavoritesRepository().fetchIds('ingredient');
      if (!mounted) return;
      setState(() => _isFavorite = ids.contains(widget.id));
    } on Exception {
      // 收藏状态加载失败不阻塞详情
    }
  }

  Future<void> _toggleFavorite() async {
    final wasFav = _isFavorite;
    setState(() => _isFavorite = !wasFav);
    try {
      final repo = FavoritesRepository();
      if (wasFav) {
        await repo.remove('ingredient', widget.id);
      } else {
        await repo.add('ingredient', widget.id);
      }
    } on Exception {
      if (!mounted) return;
      setState(() => _isFavorite = wasFav);
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasFav ? l10n.favoritesRemoveFailed : l10n.favoritesAddFailed,
          ),
        ),
      );
    }
  }

  /// 只有真的存在替代/回退/从属关系（或已算出非 direct 折算价）时，
  /// 才显示「含替代/从属」开关；胡萝卜这类没有任何关系的原料不该出现。
  bool _showComputedSwitch(IngredientDetailPageState state) {
    const relationTypes = {'fallback', 'substitutable', 'contains', 'recipe'};
    final h = state.hierarchy;
    final relations = <HierarchyRelation>[
      ...?h?.parentRelations,
      ...?h?.childRelations,
      for (final e in (h?.expandedRelations ??
          const <ExpandedIngredientRelations>[])) ...[
        ...e.parentRelations,
        ...e.childRelations,
      ],
    ];
    if (relations.any((r) => relationTypes.contains(r.relationType))) {
      return true;
    }
    // name_match 这类没有显式关系的命中：已经拿到非直接价时也保留开关
    return state.computedPoints.any((p) => p.source != 'direct');
  }

  /// 当前生效链摘要：优先取最新一个非 direct 折算点的链路，
  /// 否则取任一商家的折算行链路；全是 direct 时为 null。
  String? _activeFallbackChain(IngredientDetailPageState state) {
    for (final point in state.computedPoints.reversed) {
      final chain = point.chain;
      if (chain != null && chain.isNotEmpty) return chain;
    }
    for (final price in state.merchantPrices) {
      if (price.isDerived) {
        final chain = price.chain;
        if (chain != null && chain.isNotEmpty) return chain;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(ingredientDetailPageProvider(widget.id));
    final ingredient = state.ingredient?.mergedWithPending();

    if (state.error != null && ingredient == null) {
      return Scaffold(
        appBar: ShellAppBar(title: Text(l10n.ingredientDetailTitle)),
        body: ErrorDisplay(
          message: state.error!,
          onRetry: () =>
              ref.read(ingredientDetailPageProvider(widget.id).notifier).load(),
        ),
      );
    }
    if (ingredient == null) {
      return Scaffold(
        appBar: ShellAppBar(title: Text(l10n.ingredientDetailTitle)),
        body: LoadingIndicator(message: l10n.commonLoading),
      );
    }

    final notifier = ref.read(ingredientDetailPageProvider(widget.id).notifier);
    final user = ref.watch(authProvider).user;
    final isAdmin = user?.isAdmin ?? false;
    final userCurrency = ref.read(displayCurrencyProvider);
    final modifications = <String>{
      for (final field
          in ingredient.pendingProposal?.updateData.keys ?? const <String>[])
        switch (field) {
          'name' => l10n.ingredientPendingName,
          'category_id' => l10n.ingredientPendingCategory,
          'aliases' => l10n.ingredientPendingAliases,
          _ => field,
        },
      if (state.nutrition?.pendingProposal != null)
        l10n.journeyPendingNutrition,
      if (state.units.any((unit) => unit.isPending))
        l10n.journeyPendingCustomUnits,
      if (state.densities.any((density) => density.isPending))
        l10n.journeyPendingDensity,
      if (_hasPendingHierarchy(state)) l10n.journeyPendingHierarchy,
    };
    final deletions = <String>{
      if (ingredient.pendingProposal?.action == 'delete')
        l10n.journeyBasicInformation,
      if (state.deletedUnitIds.isNotEmpty) l10n.journeyPendingCustomUnits,
      if (state.deletedDensityIds.isNotEmpty) l10n.journeyPendingDensity,
      if (state.deletedHierarchyIds.isNotEmpty) l10n.journeyPendingHierarchy,
    };
    final rail = context.shellRailMode;
    if (rail) {
      context.publishShellActions(actions: [
        ShellAction(
          icon: _isFavorite ? Icons.favorite : Icons.favorite_border,
          label: _isFavorite ? l10n.favoritesRemove : l10n.favoritesAdd,
          onPressed: _toggleFavorite,
        ),
        ShellAction(
          icon: Icons.payments_outlined,
          label: l10n.journeyRecordPrice,
          onPressed: () => _openRecordPrice(notifier, state, ingredient),
        ),
        ShellAction(
          icon: Icons.more_vert,
          label: l10n.commonEdit,
          onPressed: () => _showActionSheet(notifier, ingredient, l10n),
        ),
      ]);
    }

    final cBasic = _BasicInfoCard(
      ingredient: ingredient,
      categoriesAsync: ref.watch(ingredientCategoriesProvider),
      onEdit: () => _openEditBasicPage(notifier, ingredient),
    );
    final cLatest = _LatestPriceCard(
      latest: state.latestPrice,
      merchantPrices: state.merchantPrices,
      loadingLatest: state.loadingLatest,
      loadingMerchants: state.loadingMerchants,
      currency: userCurrency,
      fallbackChain: _activeFallbackChain(state),
      regionCards: state.regionPriceCards,
      loadingRegionPrices: state.loadingRegionPrices,
      dimensionRegion: state.priceDimensionRegion,
      hasRegionComparison: state.regionSeries.length >= 2,
      onDimensionChanged: notifier.setPriceDimension,
    );
    final cProducts = _RelatedProductsCard(
      products: state.products,
      productPrices: state.productPrices,
      loading: state.loadingProducts,
      currency: userCurrency,
      onLoadPrice: notifier.loadProductPrice,
      onAdd: () => _openAddProductPage(notifier, ingredient),
      onEdit: (p) => _openEditProductPage(notifier, ingredient, p),
      onDelete: (p) => _confirmDeleteProduct(notifier, p),
    );
    final cRecords = _PriceRecordsCard(
      records: state.records,
      loading: state.loadingRecords,
      hasMore: state.recordsHasMore,
      products: state.products,
      currency: userCurrency,
      onLoadMore: notifier.loadMoreRecords,
      onAdd: () => _openAddRecord(notifier, state, ingredient),
      onEdit: (r) => _openEditRecord(notifier, state, r),
      onDelete: (r) => _confirmDeleteRecord(notifier, r),
    );
    final cRecipes = _RelatedRecipesCard(
      recipes: state.recipes,
      loading: state.loadingRecipes,
      hasMore: state.recipesHasMore,
      onLoadMore: notifier.loadMoreRecipes,
    );
    final cNutrition = NutritionCard(
      entityType: 'ingredient',
      entityId: widget.id,
      entityName: ingredient.name,
      nutrition: state.nutrition,
      loading: state.loadingNutrition,
      saving: state.savingNutrition,
      onRefresh: notifier.refreshNutrition,
      onSave: notifier.saveNutrition,
    );
    final cHierarchy = _HierarchyCard(
      currentId: widget.id,
      currentName: ingredient.name,
      data: state.hierarchy,
      loading: state.loadingHierarchy,
      onAdd: () => _openHierarchyPage(notifier, isAdmin),
      onEditStrength: (relation) => _openHierarchyPage(notifier, isAdmin),
      onDelete: (relation) => _openHierarchyPage(notifier, isAdmin),
    );
    final cUnits = EntityUnitsCard(
      entityType: 'ingredient',
      entityId: widget.id,
      entityName: ingredient.name,
      units: state.units,
      unmappedUnits: state.unmappedUnits,
      densities: state.densities,
      globalUnitOptions: state.globalUnitOptions,
      loading: state.loadingUnits,
      isAdmin: isAdmin,
      effectiveDensityKgM3: state.effectiveDensityKgM3,
      onAddUnit: (input) => notifier.addUnit(
        unitName: input.unitName,
        conversionFactor: input.conversionFactor,
        weightPerUnit: input.weightPerUnit,
        weightUnitId: input.weightUnitId,
        weightUnitOverrideId: input.weightUnitOverrideId,
        isDefault: input.isDefault,
        isAdmin: isAdmin,
      ),
      onEditUnit: (unitId, input) => notifier.updateUnit(
        unitId,
        unitName: input.unitName,
        conversionFactor: input.conversionFactor,
        weightPerUnit: input.weightPerUnit,
        weightUnitId: input.weightUnitId,
        weightUnitOverrideId: input.weightUnitOverrideId,
        isDefault: input.isDefault,
        isAdmin: isAdmin,
      ),
      onDeleteUnit: notifier.deleteUnit,
      onAddDensity: (input) => notifier.addDensity(
        density: input.density,
        condition: input.condition,
        isAdmin: isAdmin,
      ),
      onDeleteDensity: notifier.deleteDensity,
      extraSections: [
        EntityQuantityLinksSection(
          entityType: 'ingredient',
          entityId: widget.id,
          entityName: ingredient.name,
          currency: userCurrency,
        ),
      ],
    );
    final cTrend = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: CostTrendChart(
          points: state.chartPoints,
          computedPoints: state.computedPoints,
          includeComputed: state.includeComputed,
          showComputedSwitch: _showComputedSwitch(state),
          onIncludeComputedChange: notifier.setIncludeComputed,
          merchantSeries: state.priceDimensionRegion
              ? [
                  for (final s in state.regionSeries)
                    PriceMerchantSeries(
                      merchantId: s.regionId,
                      name: s.name,
                      points: s.points,
                      recordDays: s.recordDays,
                    ),
                ]
              : state.merchantSeries,
          compareLabel: state.priceDimensionRegion
              ? AppLocalizations.of(context).compareByRegion
              : null,
          compareSuffixBuilder: state.priceDimensionRegion
              ? (n) => AppLocalizations.of(context).compareRegionsSuffix(n)
              : null,
          recordDays: state.chartRecordDays,
          loading: state.loadingChart,
          userCurrency: userCurrency,
          onRangeChange: (days) => notifier.reloadChart(days),
        ),
      ),
    );
    return Scaffold(
      appBar: ShellAppBar(
        // 标题 = 原料名（可省略，长按看全名）+ 类型标签；名称必须包在
        // Flexible 里，否则长名会把 chip 挤出工具栏。
        title: AppTitleTooltip(
          message: ingredient.name,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(ingredient.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(l10n.ingredientChip,
                    style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _isFavorite ? theme.colorScheme.error : null,
            ),
            tooltip: _isFavorite ? l10n.favoritesRemove : l10n.favoritesAdd,
            onPressed: _toggleFavorite,
          ),
          IconButton(
            icon: const Icon(Icons.payments_outlined),
            tooltip: l10n.journeyRecordPrice,
            onPressed: () => _openRecordPrice(notifier, state, ingredient),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'edit') {
                _openEditBasicPage(notifier, ingredient);
              } else if (v == 'merge') {
                _openMergeDialog(notifier, ingredient);
              } else if (v == 'delete') {
                _confirmDelete(notifier, ingredient);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'edit',
                child: Text(l10n.commonEdit),
              ),
              PopupMenuItem(
                value: 'merge',
                child: Text(l10n.ingredientMergeIntoOther),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(l10n.ingredientDeleteIngredient),
              ),
            ],
          ),
          // 刷新走 body 的下拉刷新，AppBar 不放刷新按钮，给标题留宽度。
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => notifier.load(initialDays: 30),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (modifications.isNotEmpty || deletions.isNotEmpty) ...[
              PendingChangeBanner(
                modifications: modifications,
                deletions: deletions,
              ),
              const SizedBox(height: 16),
            ],
            DetailTwoColumn.rows(
              // 单列：保持移动端原有顺序（单位在层级之前）。
              single: [
                cBasic,
                cLatest,
                cTrend,
                cProducts,
                cRecords,
                cRecipes,
                cNutrition,
                cUnits,
                cHierarchy,
              ],
              // 双列：严格对齐 web IngredientDetail 桌面 CSS Grid（≥960）。
              rows: [
                [cBasic, cLatest],
                [cProducts, cTrend],
                [cRecipes, cRecords],
                [
                  cNutrition,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      cHierarchy,
                      const SizedBox(height: 16),
                      cUnits,
                    ],
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 竖条里的「⋮」动作：编辑 / 合并 / 删除。
  Future<void> _showActionSheet(
    IngredientDetailPageNotifier notifier,
    dynamic ingredient,
    AppLocalizations l10n,
  ) async {
    final action = await showAppBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(l10n.commonEdit),
              onTap: () => Navigator.of(ctx).pop('edit'),
            ),
            ListTile(
              leading: const Icon(Icons.merge_type),
              title: Text(l10n.ingredientMergeIntoOther),
              onTap: () => Navigator.of(ctx).pop('merge'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(l10n.ingredientDeleteIngredient),
              onTap: () => Navigator.of(ctx).pop('delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'edit') {
      _openEditBasicPage(notifier, ingredient);
    } else if (action == 'merge') {
      _openMergeDialog(notifier, ingredient);
    } else if (action == 'delete') {
      _confirmDelete(notifier, ingredient);
    }
  }

  // ---- 记录价格 ----
  bool _hasPendingHierarchy(IngredientDetailPageState state) {
    final hierarchy = state.hierarchy;
    if (hierarchy == null) return false;
    return [
      ...hierarchy.parentRelations,
      ...hierarchy.childRelations,
    ].any((relation) => relation.isPending);
  }

  Future<void> _openRecordPrice(
    IngredientDetailPageNotifier notifier,
    IngredientDetailPageState state,
    Ingredient ingredient,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (state.products.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.ingredientNoLinkedProducts)),
        );
      }
      return;
    }
    await _openAddRecord(notifier, state, ingredient);
  }

  Future<void> _openAddRecord(
    IngredientDetailPageNotifier notifier,
    IngredientDetailPageState state,
    Ingredient ingredient,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (!mounted) return;
    final matched = state.products.firstWhere(
      (product) => product.name == ingredient.name,
      orElse: () => state.products.first,
    );
    final saved = await context.push<bool>(
      '/prices/record',
      extra: PriceRecordFormPrefill(
        product: matched,
        ingredientId: widget.id,
      ),
    );
    if (saved == true && mounted) {
      await notifier.load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.ingredientPriceRecorded)),
        );
      }
    }
  }

  Future<void> _openEditRecord(
    IngredientDetailPageNotifier notifier,
    IngredientDetailPageState state,
    PriceRecord record,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (!mounted) return;
    final merchants = await loadEditScreenMerchants();
    if (!mounted) return;
    final result = await context.push<PriceRecordFormResult>(
      '/prices/record/edit',
      extra: PriceRecordFormArguments(
        merchants: merchants,
        products: [
          for (final p in state.products) ProductOption(p.id, p.name),
        ],
        fixedProductId: record.productId,
        initialPrice: record.price,
        initialQuantity: record.quantity,
        initialUnit: record.unit,
        initialMerchantId: record.merchantId,
        initialRecordType: record.recordType,
        initialRecordedAt: DateTime.tryParse(record.recordedAt),
        initialNotes: record.notes,
        initialCurrency: record.currency,
      ),
    );
    if (result == null || !mounted) return;
    try {
      await notifier.updateRecord(
        record.id,
        price: result.price,
        quantity: result.quantity,
        unit: result.unit,
        merchantId: result.merchantId,
        productId: result.productId,
        recordType: result.recordType,
        recordedAt: result.recordedAt,
        notes: result.notes,
        currency: result.currency,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.journeyUpdated)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.journeyUpdateFailed)),
        );
      }
    }
  }

  Future<void> _confirmDeleteRecord(
    IngredientDetailPageNotifier notifier,
    PriceRecord record,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.journeyDeleteRecordTitle),
        content: Text(l10n.journeyDeleteRecordMessage(record.productName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await notifier.deleteRecord(record.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.journeyDeleted)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.journeyDeleteFailed)),
        );
      }
    }
  }

  // ---- 基本信息编辑 ----
  Future<void> _openEditBasicPage(
    IngredientDetailPageNotifier notifier,
    Ingredient ingredient,
  ) async {
    final l10n = AppLocalizations.of(context);
    final result = await context.push<IngredientFormResult>(
      '/ingredients/${ingredient.id}/edit',
      extra: ingredient,
    );
    if (result?.saved == true && mounted) {
      await notifier.load(initialDays: 30);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result!.pending
                  ? (result.message.isEmpty
                      ? l10n.journeyEditSubmitted
                      : result.message)
                  : l10n.journeyBasicInfoSaved,
            ),
          ),
        );
      }
    }
  }

  // ---- 关联商品添加/编辑/删除 ----
  Future<void> _openAddProductPage(
    IngredientDetailPageNotifier notifier,
    Ingredient ingredient,
  ) async {
    // 新增商品页带回的是 ProductFormResult（泛型写 bool 时完成结果会抛类型错误，
    // 刷新分支永远走不到）
    final saved = await context.push<ProductFormResult>(
      '/products/new',
      extra: ingredient,
    );
    if (saved?.saved == true && mounted) {
      await notifier.refreshProducts();
    }
  }

  Future<void> _openEditProductPage(
    IngredientDetailPageNotifier notifier,
    Ingredient ingredient,
    Product product,
  ) async {
    final saved = await context.push<bool>(
      '/products/${product.id}/edit',
      extra: product,
    );
    if (saved == true && mounted) {
      await notifier.refreshProducts();
    }
  }

  Future<void> _confirmDeleteProduct(
    IngredientDetailPageNotifier notifier,
    Product product,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.journeyDeleteProductTitle),
        content: Text(l10n.journeyDeleteProductMessage(product.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final review = await notifier.deleteProduct(product.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            review.pending
                ? (review.message.isEmpty
                    ? l10n.journeyDeleteProposalSubmitted
                    : review.message)
                : l10n.journeyProductDeleted,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.journeyDeleteFailed)),
        );
      }
    }
  }

  // ---- 合并到其他原料 / 删除原料 ----
  Future<void> _openMergeDialog(
    IngredientDetailPageNotifier notifier,
    Ingredient ingredient,
  ) async {
    final l10n = AppLocalizations.of(context);
    final repository = IngredientRepository();
    Ingredient? target;
    bool merging = false;
    Timer? searchDebounce;
    Completer<List<Ingredient>>? pendingSearch;
    int searchSeq = 0;
    String? activeQuery;

    Future<List<Ingredient>> searchIngredients(String query) {
      final q = query.trim();
      if (q.isNotEmpty &&
          activeQuery == q &&
          pendingSearch != null &&
          !pendingSearch!.isCompleted) {
        return pendingSearch!.future;
      }

      final seq = ++searchSeq;
      searchDebounce?.cancel();
      final completer = pendingSearch;
      pendingSearch = null;
      activeQuery = null;
      if (completer != null && !completer.isCompleted) {
        completer.complete(const <Ingredient>[]);
      }
      if (q.isEmpty) return Future.value(const <Ingredient>[]);

      final nextCompleter = Completer<List<Ingredient>>();
      pendingSearch = nextCompleter;
      activeQuery = q;
      searchDebounce = Timer(const Duration(milliseconds: 300), () async {
        try {
          final page = await repository.search(search: q, limit: 20);
          final result = seq == searchSeq
              ? page.items.where((i) => i.id != widget.id).toList()
              : const <Ingredient>[];
          if (pendingSearch == nextCompleter && !nextCompleter.isCompleted) {
            pendingSearch = null;
            activeQuery = null;
            nextCompleter.complete(result);
          }
        } catch (_) {
          if (pendingSearch == nextCompleter && !nextCompleter.isCompleted) {
            pendingSearch = null;
            activeQuery = null;
            nextCompleter.complete(const <Ingredient>[]);
          }
        }
      });
      return nextCompleter.future;
    }

    void cancelSearch() {
      searchSeq++;
      searchDebounce?.cancel();
      searchDebounce = null;
      final completer = pendingSearch;
      pendingSearch = null;
      activeQuery = null;
      if (completer != null && !completer.isCompleted) {
        completer.complete(const <Ingredient>[]);
      }
    }

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: Text(l10n.ingredientMergeTitle),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(l10n.ingredientMergeDescription),
                ),
                Autocomplete<Ingredient>(
                  displayStringForOption: (i) => i.name,
                  optionsBuilder: (value) => searchIngredients(value.text),
                  onSelected: (i) {
                    setDialogState(() => target = i);
                    // 选中即释放焦点：防抖搜索是异步 optionsBuilder，点选后
                    // 未完成的请求一完成就会因焦点仍挂在输入框而把刚收起的
                    // 下拉重新弹出（SDK _updateOptionsViewVisibility）。
                    FocusManager.instance.primaryFocus?.unfocus();
                  },
                  fieldViewBuilder: (
                    ctx,
                    controller,
                    focusNode,
                    onFieldSubmitted,
                  ) =>
                      TextField(
                    controller: controller,
                    focusNode: focusNode,
                    decoration: InputDecoration(
                      labelText: l10n.ingredientMergeSearchHint,
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => onFieldSubmitted(),
                    onChanged: (value) {
                      // 文本改动后原选择失效，需重新点选。
                      if (target != null && target!.name != value.trim()) {
                        setDialogState(() => target = null);
                      }
                    },
                  ),
                ),
                if (target != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      l10n.ingredientMergeConfirmText(
                        ingredient.name,
                        target!.name,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: merging ? null : () => Navigator.of(dialogCtx).pop(),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: target == null || merging
                  ? null
                  : () async {
                      final selected = target!;
                      // 二次确认
                      final ok = await showDialog<bool>(
                        context: dialogCtx,
                        builder: (confirmCtx) => AlertDialog(
                          title: Text(l10n.ingredientConfirmMerge),
                          content: Text(
                            l10n.ingredientMergeConfirmText(
                              ingredient.name,
                              selected.name,
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(confirmCtx).pop(false),
                              child: Text(l10n.commonCancel),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    Theme.of(confirmCtx).colorScheme.error,
                              ),
                              onPressed: () =>
                                  Navigator.of(confirmCtx).pop(true),
                              child: Text(l10n.ingredientConfirmMerge),
                            ),
                          ],
                        ),
                      );
                      if (ok != true) return;
                      setDialogState(() => merging = true);
                      try {
                        final review =
                            await IngredientRepository().mergeIngredient(
                          sourceIngredientId: widget.id,
                          targetIngredientId: selected.id,
                        );
                        if (dialogCtx.mounted) {
                          Navigator.of(dialogCtx).pop();
                        }
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              review.pending
                                  ? (review.message.isEmpty
                                      ? l10n.ingredientMergeProposalSubmitted
                                      : review.message)
                                  : (review.message.isEmpty
                                      ? l10n.ingredientMergeSuccess
                                      : review.message),
                            ),
                          ),
                        );
                        // 管理员直写：跳转到目标原料；待审：留在当前页
                        if (review.applied) {
                          context.go('/ingredients/${selected.id}');
                        } else {
                          await notifier.load(initialDays: 30);
                        }
                      } catch (_) {
                        if (dialogCtx.mounted) {
                          setDialogState(() => merging = false);
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(l10n.ingredientMergeFailed),
                            ),
                          );
                        }
                      }
                    },
              child: Text(
                merging ? l10n.commonSaving : l10n.ingredientConfirmMerge,
              ),
            ),
          ],
        ),
      ),
    );
    cancelSearch();
  }

  Future<void> _confirmDelete(
    IngredientDetailPageNotifier notifier,
    Ingredient ingredient,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.ingredientConfirmDelete),
        content: Text(l10n.ingredientDeleteConfirmText(ingredient.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final review = await IngredientRepository().deleteIngredient(widget.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            review.pending
                ? (review.message.isEmpty
                    ? l10n.ingredientDeleteProposalSubmitted
                    : review.message)
                : l10n.ingredientDeleted,
          ),
        ),
      );
      if (review.applied) context.go('/ingredients');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.ingredientDeleteFailed)),
        );
      }
    }
  }

  // ---- 层级关系 ----

  Future<void> _openHierarchyPage(
    IngredientDetailPageNotifier notifier,
    bool isAdmin,
  ) async {
    final state = ref.read(ingredientDetailPageProvider(widget.id));
    final ingredient = state.ingredient?.mergedWithPending();
    if (ingredient == null || !mounted) return;
    await context.push<bool>(
      '/ingredients/${widget.id}/hierarchy',
      extra: IngredientHierarchyArguments(
        ingredientId: widget.id,
        ingredientName: ingredient.name,
        hierarchyData: state.hierarchy,
        loading: state.loadingHierarchy,
        isAdmin: isAdmin,
        onAdd: (input) => notifier.addHierarchyRelation(
          parentId: widget.id,
          childId: input.targetId,
          relationType: input.relationType,
          strength: input.strength,
          factor: input.factor,
          isAdmin: isAdmin,
        ),
        onUpdateStrength: (input) => notifier.updateHierarchyRelation(
          input.relationId,
          strength: input.strength,
          factor: input.factor,
          isAdmin: isAdmin,
        ),
        onDelete: notifier.deleteHierarchyRelation,
      ),
    );
  }
}

// ---- 基本信息卡 ----

class _BasicInfoCard extends StatelessWidget {
  final Ingredient ingredient;
  final AsyncValue<List<IngredientCategory>> categoriesAsync;
  final VoidCallback onEdit;

  const _BasicInfoCard({
    required this.ingredient,
    required this.categoriesAsync,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final categories = categoriesAsync.valueOrNull;
    final matchedCategory = categories?.where(
      (item) => item.id == ingredient.categoryId,
    );
    final category = matchedCategory?.firstOrNull?.localizedDisplayName(l10n) ??
        ingredient.category;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline,
                    color: theme.colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.journeyBasicInformation,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  tooltip: l10n.commonEdit,
                  visualDensity: VisualDensity.compact,
                  onPressed: onEdit,
                ),
              ],
            ),
            const Divider(height: 8),
            if (category != null)
              _InfoRow(
                icon: Icons.folder_outlined,
                label: l10n.ingredientCategory,
                value: category,
              ),
            if (ingredient.makingRecipeName != null)
              _InfoRow(
                icon: Icons.soup_kitchen_outlined,
                label: l10n.ingredientMakingSource,
                value: l10n.ingredientMadeFrom(
                  ingredient.makingRecipeName!,
                ),
              ),
            if (ingredient.aliases.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.tag_outlined,
                        size: 16, color: theme.colorScheme.outline),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final alias in ingredient.aliases)
                            Chip(
                              label: Text(alias),
                              labelStyle: theme.textTheme.bodySmall,
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (ingredient.createdAt != null)
              _InfoRow(
                icon: Icons.calendar_today_outlined,
                label: l10n.journeyCreatedAt,
                value: _fmtDateTime(ingredient.createdAt!),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.outline),
          const SizedBox(width: 12),
          Text(label,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.outline)),
          const SizedBox(width: 4),
          Text(':',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.outline)),
          const SizedBox(width: 4),
          Expanded(
            child: Text(value, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

// ---- 最新价格卡 ----

class _LatestPriceCard extends StatelessWidget {
  final LatestPriceInfo? latest;
  final List<MerchantPrice> merchantPrices;
  final bool loadingLatest;
  final bool loadingMerchants;
  final String currency;

  /// 当前生效来源不是 direct 时的链路摘要（如「鲜 → 干（1 kg 干 = 3 kg 鲜）」）。
  final String? fallbackChain;

  /// 跨地区对比（维度切换：商家 / 地区）
  final List<RegionCardData> regionCards;
  final bool loadingRegionPrices;
  final bool dimensionRegion;
  final bool hasRegionComparison;
  final ValueChanged<bool> onDimensionChanged;

  const _LatestPriceCard({
    required this.latest,
    required this.merchantPrices,
    required this.loadingLatest,
    required this.loadingMerchants,
    required this.currency,
    this.fallbackChain,
    this.regionCards = const [],
    this.loadingRegionPrices = false,
    this.dimensionRegion = false,
    this.hasRegionComparison = false,
    required this.onDimensionChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.payments_outlined,
                    color: theme.colorScheme.tertiary, size: 20),
                const SizedBox(width: 8),
                Text(l10n.journeyLatestPrice,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
            const Divider(height: 16),
            if (fallbackChain != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.alt_route,
                        size: 16, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.ingredientActiveFallbackSummary(fallbackChain!),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (loadingLatest && latest == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else if (latest?.price == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(l10n.journeyNoPriceData,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.outline)),
              )
            else ...[
              Text(
                '${formatMoney(latest!.price!, currency)}'
                '${latest!.unit == null ? '' : ' / ${latest!.unit}'}',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.tertiary,
                ),
              ),
              if (latest!.date != null)
                Text(
                  _fmtDate(latest!.date!),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
            ],
            const SizedBox(height: 8),
            // 维度切换（商家 / 地区）：有 ≥2 个有数据地区时出现，紧凑靠右
            if (hasRegionComparison)
              Align(
                alignment: Alignment.centerRight,
                child: _PriceDimensionToggle(
                  dimensionRegion: dimensionRegion,
                  onChanged: onDimensionChanged,
                ),
              ),
            if (dimensionRegion)
              RegionPriceCardList(
                cards: regionCards,
                loading: loadingRegionPrices,
                userCurrency: currency,
              )
            else
              MerchantPriceList(
                prices: merchantPrices,
                loading: loadingMerchants,
                userCurrency: currency,
              ),
          ],
        ),
      ),
    );
  }
}

/// 价格维度切换（商家 / 地区）：紧凑分段按钮，仅占卡片内一行右侧。
class _PriceDimensionToggle extends StatelessWidget {
  final bool dimensionRegion;
  final ValueChanged<bool> onChanged;

  const _PriceDimensionToggle({
    required this.dimensionRegion,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SegmentedButton<bool>(
      segments: [
        ButtonSegment(
            value: false,
            label: Text(l10n.chartByMerchant,
                style: const TextStyle(fontSize: 12))),
        ButtonSegment(
            value: true,
            label: Text(l10n.compareByRegion,
                style: const TextStyle(fontSize: 12))),
      ],
      selected: {dimensionRegion},
      onSelectionChanged: (selection) {
        if (selection.isNotEmpty) onChanged(selection.first);
      },
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
    );
  }
}

// ---- 关联商品卡 ----

class _RelatedProductsCard extends StatelessWidget {
  final List<Product> products;
  final Map<int, LatestPriceInfo> productPrices;
  final bool loading;
  final String currency;
  final ValueChanged<int> onLoadPrice;
  final VoidCallback onAdd;
  final ValueChanged<Product> onEdit;
  final ValueChanged<Product> onDelete;

  const _RelatedProductsCard({
    required this.products,
    required this.productPrices,
    required this.loading,
    required this.currency,
    required this.onLoadPrice,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.inventory_2_outlined,
                    color: theme.colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                // 标题可收缩（详情页双列 ≈300 宽时不溢出），计数 chip 跟随其后
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          l10n.journeyRelatedProducts,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (products.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Chip(
                          label: Text(formatNumber(products.length)),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                      ],
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.commonAdd),
                ),
              ],
            ),
            const Divider(height: 8),
            if (loading && products.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else if (products.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.inventory_2_outlined,
                          size: 40, color: theme.colorScheme.outlineVariant),
                      const SizedBox(height: 8),
                      Text(l10n.journeyNoRelatedProducts,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: theme.colorScheme.outline)),
                    ],
                  ),
                ),
              )
            else
              for (final p in products) ...[
                _RelatedProductRow(
                  product: p,
                  latest: productPrices[p.id],
                  currency: currency,
                  onTap: () => context.push('/products/${p.id}'),
                  onLoadPrice: () => onLoadPrice(p.id),
                  onEdit: () => onEdit(p),
                  onDelete: () => onDelete(p),
                ),
                const Divider(height: 1),
              ],
          ],
        ),
      ),
    );
  }
}

class _RelatedProductRow extends StatefulWidget {
  final Product product;
  final LatestPriceInfo? latest;
  final String currency;
  final VoidCallback onTap;
  final VoidCallback onLoadPrice;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RelatedProductRow({
    required this.product,
    required this.latest,
    required this.currency,
    required this.onTap,
    required this.onLoadPrice,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_RelatedProductRow> createState() => _RelatedProductRowState();
}

class _RelatedProductRowState extends State<_RelatedProductRow> {
  @override
  void initState() {
    super.initState();
    Future.microtask(widget.onLoadPrice);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final p = widget.product;
    final latest = widget.latest;
    return InkWell(
      onTap: widget.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              foregroundColor: theme.colorScheme.onPrimaryContainer,
              radius: 18,
              child: Text(
                p.name.isNotEmpty ? p.name.characters.first : '?',
                style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  if (p.brand != null)
                    Text(p.brand!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.colorScheme.outline)),
                ],
              ),
            ),
            if (latest != null && latest.price != null)
              Text(
                '${formatMoney(latest.price!, widget.currency)}'
                '${latest.unit == null ? '' : ' / ${latest.unit}'}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.tertiary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 18),
              tooltip: l10n.commonEdit,
              visualDensity: VisualDensity.compact,
              onPressed: widget.onEdit,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 18),
              tooltip: l10n.commonDelete,
              visualDensity: VisualDensity.compact,
              color: theme.colorScheme.error,
              onPressed: widget.onDelete,
            ),
            Icon(DirectionalIcons.forwardChevron(context),
                size: 20, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

// ---- 价格记录卡 ----

class _PriceRecordsCard extends StatelessWidget {
  final List<PriceRecord> records;
  final bool loading;
  final bool hasMore;
  final List<Product> products;
  final String currency;
  final VoidCallback onLoadMore;
  final VoidCallback onAdd;
  final ValueChanged<PriceRecord> onEdit;
  final ValueChanged<PriceRecord> onDelete;

  const _PriceRecordsCard({
    required this.records,
    required this.loading,
    required this.hasMore,
    required this.products,
    required this.currency,
    required this.onLoadMore,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.history, color: theme.colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.journeyPriceRecords,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                if (products.isNotEmpty)
                  TextButton.icon(
                    onPressed: onAdd,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(l10n.journeyAddRecord),
                  ),
              ],
            ),
            const Divider(height: 8),
            if (loading && records.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else if (records.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(l10n.journeyNoPriceRecords,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.colorScheme.outline)),
                ),
              )
            else ...[
              for (final r in records)
                _RecordRow(
                  record: r,
                  currency: currency,
                  onEdit: () => onEdit(r),
                  onDelete: () => onDelete(r),
                ),
              if (hasMore)
                Center(
                  child: TextButton(
                    onPressed: loading ? null : onLoadMore,
                    child: Text(
                      loading ? l10n.commonLoading : l10n.journeyLoadMore,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  final PriceRecord record;
  final String currency;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RecordRow({
    required this.record,
    required this.currency,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final r = record;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: theme.colorScheme.tertiaryContainer,
            foregroundColor: theme.colorScheme.onTertiaryContainer,
            radius: 18,
            child: const Icon(Icons.receipt_long, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.productName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 2,
                  children: [
                    Text(
                      '${formatMoneyWithConvert(
                        r.price,
                        r.currency,
                        currency,
                        exchangeRate: r.exchangeRate,
                      )} / ${_fmtQty(r.quantity)}'
                      '${r.unit.isEmpty ? '' : ' ${r.unit}'}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    MassJinNote(
                      quantity: r.quantity,
                      unit: r.unit,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${r.merchantName ?? l10n.journeyUnknownMerchant}'
                  ' · ${_fmtDateTime(r.recordedAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 18),
            onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'edit', child: Text(l10n.commonEdit)),
              PopupMenuItem(value: 'delete', child: Text(l10n.commonDelete)),
            ],
          ),
        ],
      ),
    );
  }
}

// ---- 关联菜谱卡 ----

class _RelatedRecipesCard extends StatelessWidget {
  final List<IngredientRecipeRef> recipes;
  final bool loading;
  final bool hasMore;
  final VoidCallback onLoadMore;

  const _RelatedRecipesCard({
    required this.recipes,
    required this.loading,
    required this.hasMore,
    required this.onLoadMore,
  });

  /// 一个菜谱里该食材的全部用量文本，对齐 Web formatUsages：
  /// 数值类（精确值或区间）加「/ N 份」，模糊量不加；多条用分号合并
  String _usageText(IngredientRecipeRef r, AppLocalizations l10n) {
    final servings = r.servings > 0 ? r.servings : 1;
    return r.usages.map((u) {
      final text = u.display;
      final isNumeric = u.quantity > 0 || u.quantityRange != null;
      return isNumeric
          ? '$text / ${l10n.journeyServings(formatNumber(servings))}'
          : text;
    }).join(l10n.commonListSeparator);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.menu_book_outlined,
                    color: theme.colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Text(l10n.journeyRelatedRecipes,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                if (recipes.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Chip(
                    label: Text('${formatNumber(recipes.length)}+'),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ],
            ),
            const Divider(height: 8),
            if (loading && recipes.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else if (recipes.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(l10n.journeyNoRelatedRecipes,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.colorScheme.outline)),
                ),
              )
            else ...[
              for (final r in recipes) ...[
                InkWell(
                  onTap: () => context.push('/recipes/${r.id}'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          foregroundColor: theme.colorScheme.onPrimaryContainer,
                          radius: 18,
                          child: Text(
                            r.name.isNotEmpty ? r.name.characters.first : '?',
                            style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium
                                      ?.copyWith(fontWeight: FontWeight.w600)),
                              if (r.usages.isNotEmpty || r.category != null)
                                Text(
                                  [
                                    if (r.usages.isNotEmpty)
                                      l10n.journeyUsage(_usageText(r, l10n)),
                                    r.category ?? '',
                                  ].where((s) => s.isNotEmpty).join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.outline),
                                ),
                            ],
                          ),
                        ),
                        Icon(DirectionalIcons.forwardChevron(context),
                            size: 20, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1),
              ],
              if (hasMore)
                Center(
                  child: TextButton(
                    onPressed: loading ? null : onLoadMore,
                    child: Text(
                      loading ? l10n.commonLoading : l10n.journeyLoadMore,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---- 层级关系卡 ----

class _HierarchyCard extends StatelessWidget {
  final int currentId;
  final String currentName;
  final IngredientHierarchyData? data;
  final bool loading;
  final VoidCallback onAdd;
  final ValueChanged<HierarchyRelation> onEditStrength;
  final ValueChanged<HierarchyRelation> onDelete;

  const _HierarchyCard({
    required this.currentId,
    required this.currentName,
    required this.data,
    required this.loading,
    required this.onAdd,
    required this.onEditStrength,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final hierarchy = data;
    final relations = [
      ...?hierarchy?.childRelations,
      ...?hierarchy?.parentRelations,
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.account_tree_outlined,
                    color: theme.colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.journeyPendingHierarchy,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.commonAdd),
                ),
              ],
            ),
            const Divider(height: 8),
            if (loading && hierarchy == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else if (hierarchy == null || hierarchy.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(l10n.journeyNoHierarchy,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.colorScheme.outline)),
                ),
              )
            else ...[
              HierarchyGraph(
                ingredientId: currentId,
                ingredientName: currentName,
                hierarchyData: hierarchy,
                relationFallbackName: l10n.ingredientRelationFallbackName,
              ),
              const SizedBox(height: 8),
              for (final r in relations) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _relationPairLabel(context, r, l10n),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _relationLabel(r.relationType, l10n),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                            Text(
                              l10n.journeyRelationStrength(
                                formatNumber(r.strength),
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.tune, size: 18),
                        tooltip: l10n.journeyAdjustStrength,
                        visualDensity: VisualDensity.compact,
                        onPressed: () => onEditStrength(r),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        tooltip: l10n.commonDelete,
                        visualDensity: VisualDensity.compact,
                        color: theme.colorScheme.error,
                        onPressed: () => onDelete(r),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
              ],
            ],
          ],
        ),
      ),
    );
  }

  String _relationLabel(String type, AppLocalizations l10n) => switch (type) {
        'contains' => l10n.ingredientRelationContains,
        'substitutable' => l10n.ingredientRelationSubstitutable,
        'fallback' => l10n.ingredientRelationFallback,
        _ => type,
      };

  String _relationPairLabel(
    BuildContext context,
    HierarchyRelation relation,
    AppLocalizations l10n,
  ) {
    return '${ingredientRelationEndpointDisplay(
      storedName: relation.parentName,
      ingredientId: relation.parentId,
      fallbackName: l10n.ingredientRelationFallbackName,
    )} ${DirectionalIcons.flowArrow(context)} ${ingredientRelationEndpointDisplay(
      storedName: relation.childName,
      ingredientId: relation.childId,
      fallbackName: l10n.ingredientRelationFallbackName,
    )}';
  }
}

// ---- 工具函数 ----

String _fmtQty(double q) => formatQuantity(q);

String _fmtDateTime(String iso) {
  final dt = DateTime.tryParse(iso);
  if (dt == null) return iso;
  return formatDateTime(dt.toLocal());
}

String _fmtDate(String iso) {
  final dt = DateTime.tryParse(iso);
  if (dt == null) return iso;
  return formatDate(dt.toLocal());
}
