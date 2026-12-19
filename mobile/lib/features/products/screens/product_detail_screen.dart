import 'package:dio/dio.dart' show DioException;
import 'package:flutter/material.dart';

import '../../../core/layout/shell_app_bar.dart';
import '../../../core/layout/shell_chrome.dart';
import '../../../shared/widgets/app_bottom_sheet.dart' show showAppBottomSheet;
import '../../../shared/utils/spec_parser.dart';
import '../../../shared/widgets/mass_jin_note.dart';
import '../../../shared/widgets/detail_two_column.dart';
import '../../../shared/providers/calc_context_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/i18n/app_formatters.dart' hide formatMoney;
import '../../../l10n/app_localizations.dart';
import '../../../shared/models/latest_price.dart';
import '../../../shared/models/merchant_price.dart';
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
import '../../prices/models/price_record.dart';
import '../../prices/screens/price_record_form_screen.dart';
import '../../prices/utils/price_trend.dart' show PriceMerchantSeries;
import '../../comparison/repositories/comparison_repository.dart'
    show RegionCardData;
import '../../comparison/widgets/region_price_card_list.dart';
import '../../recipes/widgets/cost_trend_chart.dart';
import '../models/product.dart';
import '../screens/product_form_screen.dart' show ProductFormResult;
import '../providers/product_provider.dart';
import '../../../shared/repositories/favorites_repository.dart';
import '../repositories/product_repository.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final int id;

  /// 测试注入：批量创建变体等直连仓储操作；缺省用真实实例。
  final ProductRepository? repository;
  const ProductDetailScreen({super.key, required this.id, this.repository});

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  bool _isFavorite = false;
  late final ProductRepository _productRepository;

  @override
  void initState() {
    super.initState();
    _productRepository = widget.repository ?? ProductRepository();
    Future.microtask(() {
      _loadFavorite();
      ref
          .read(productDetailPageProvider(widget.id).notifier)
          .load(initialDays: 30);
      final merchants = ref.read(merchantListProvider);
      if (merchants.items.isEmpty && !merchants.loading) {
        ref.read(merchantListProvider.notifier).load();
      }
    });
  }

  Future<void> _loadFavorite() async {
    try {
      final ids = await FavoritesRepository().fetchIds('product');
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
        await repo.remove('product', widget.id);
      } else {
        await repo.add('product', widget.id);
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(productDetailPageProvider(widget.id));
    final product = state.product?.mergedWithPending();

    if (state.error != null && product == null) {
      return Scaffold(
        appBar: ShellAppBar(title: Text(l10n.productDetailTitle)),
        body: ErrorDisplay(
          message: state.error!,
          onRetry: () =>
              ref.read(productDetailPageProvider(widget.id).notifier).load(),
        ),
      );
    }
    if (product == null) {
      return Scaffold(
        appBar: ShellAppBar(title: Text(l10n.productDetailTitle)),
        body: LoadingIndicator(message: l10n.commonLoading),
      );
    }

    final notifier = ref.read(productDetailPageProvider(widget.id).notifier);
    final user = ref.watch(authProvider).user;
    final isAdmin = user?.isAdmin ?? false;
    final userCurrency = ref.read(displayCurrencyProvider);
    final modifications = <String>{
      for (final field
          in product.pendingProposal?.updateData.keys ?? const <String>[])
        switch (field) {
          'name' => l10n.productPendingName,
          'spec_group_id' => l10n.productSpecGroup,
          'barcode' => l10n.productPendingBarcode,
          'ingredient_id' => l10n.productPendingLinkedIngredient,
          'aliases' => l10n.productPendingAliases,
          'tags' => l10n.productPendingTags,
          _ => field,
        },
      if (state.nutrition?.pendingProposal != null)
        l10n.journeyPendingNutrition,
      if (state.units.any((unit) => unit.isPending))
        l10n.journeyPendingCustomUnits,
      if (state.densities.any((density) => density.isPending))
        l10n.journeyPendingDensity,
    };
    final deletions = <String>{
      if (product.pendingProposal?.action == 'delete')
        l10n.journeyBasicInformation,
      if (state.deletedUnitIds.isNotEmpty) l10n.journeyPendingCustomUnits,
      if (state.deletedDensityIds.isNotEmpty) l10n.journeyPendingDensity,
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
          onPressed: () => _openAddRecord(notifier),
        ),
        ShellAction(
          icon: Icons.more_vert,
          label: l10n.productEditBasicInfo,
          onPressed: () => _showActionSheet(notifier, product, l10n),
        ),
      ]);
    }

    final cBasic = _ProductBasicInfoCard(
      product: product,
      onEdit: () => _openEditBasicPage(notifier, product),
      onIngredientTap: product.ingredientId == null
          ? null
          : () => context.push('/ingredients/${product.ingredientId}'),
    );
    final cLatest = _ProductLatestPriceCard(
      latest: state.latestPrice,
      merchantPrices: state.merchantPrices,
      loadingLatest: state.loadingLatest,
      loadingMerchants: state.loadingMerchants,
      currency: userCurrency,
      regionCards: state.regionPriceCards,
      loadingRegionPrices: state.loadingRegionPrices,
      dimensionRegion: state.priceDimensionRegion,
      hasRegionComparison: state.regionSeries.length >= 2,
      onDimensionChanged: notifier.setPriceDimension,
    );
    final cRecords = _ProductPriceRecordsCard(
      records: state.records,
      loading: state.loadingRecords,
      hasMore: state.recordsHasMore,
      currency: userCurrency,
      onLoadMore: notifier.loadMoreRecords,
      onAdd: () => _openAddRecord(notifier),
      onEdit: (r) => _openEditRecord(notifier, r),
      onDelete: (r) => _confirmDeleteRecord(notifier, r),
    );
    final cNutrition = NutritionCard(
      entityType: 'product',
      entityId: widget.id,
      entityName: product.name,
      nutrition: state.nutrition,
      // 编辑器只预填商品自身数据：展示用 nutrition 是合并值（含原料继承）
      editorNutrition: state.nutritionForEdit,
      loading: state.loadingNutrition,
      saving: state.savingNutrition,
      allowClear: true,
      onRefresh: notifier.refreshNutrition,
      onSave: notifier.saveNutrition,
      onClear: notifier.clearNutrition,
    );
    final cUnits = EntityUnitsCard(
      entityType: 'product',
      entityId: widget.id,
      entityName: product.name,
      units: state.units,
      inheritedUnits: state.inheritedUnits,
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
          entityType: 'product',
          entityId: widget.id,
          entityName: product.name,
          ingredientId: product.ingredientId,
          ingredientName: product.ingredientName,
          currency: userCurrency,
        ),
      ],
    );
    final cTrend = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: CostTrendChart(
          points: state.chartPoints,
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
        // 标题 = 商品名（可省略，长按看全名）+ 类型标签；名称必须包在
        // Flexible 里，否则长名会把 chip 挤出工具栏。
        title: AppTitleTooltip(
          message: product.name,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(product.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(l10n.productChip,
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
            onPressed: () => _openAddRecord(notifier),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'edit') {
                _openEditBasicPage(notifier, product);
              } else if (v == 'merge') {
                _openMergeDialog(notifier, product);
              } else if (v == 'split') {
                _splitToIngredient(notifier, product);
              } else if (v == 'variants') {
                _createVariants(notifier, product, l10n);
              } else if (v == 'delete') {
                _confirmDelete(notifier, product);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'edit',
                child: Text(l10n.productEditBasicInfo),
              ),
              PopupMenuItem(
                value: 'merge',
                enabled: product.ingredientId != null,
                child: Text(l10n.productMergeIntoProduct),
              ),
              PopupMenuItem(
                value: 'split',
                child: Text(l10n.productSplitToIngredient),
              ),
              PopupMenuItem(
                value: 'variants',
                enabled: product.ingredientId != null,
                child: Text(l10n.productCreateVariants),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(l10n.journeyDeleteProductTitle),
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
              // 单列：保持移动端原有顺序（价格记录 → 营养 → 单位与密度）。
              single: [
                cBasic,
                cLatest,
                cTrend,
                cRecords,
                cNutrition,
                cUnits,
              ],
              // 双列：严格对齐 web ProductDetail 桌面 CSS Grid（≥960）。
              rows: [
                [cBasic, cLatest],
                [cUnits, cTrend],
                [cNutrition, cRecords],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---- 记录价格 ----
  Future<void> _openAddRecord(ProductDetailPageNotifier notifier) async {
    final l10n = AppLocalizations.of(context);
    if (!mounted) return;
    final product = ref.read(productDetailPageProvider(widget.id)).product;
    if (product == null) return;
    final saved = await context.push<bool>(
      '/prices/record',
      extra: PriceRecordFormPrefill(
        product: product,
        lockProduct: true,
      ),
    );
    if (saved == true && mounted) {
      await notifier.load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.productPriceRecorded)),
        );
      }
    }
  }

  Future<void> _openEditRecord(
    ProductDetailPageNotifier notifier,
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
        fixedProductId: widget.id,
        fixedProductName:
            ref.read(productDetailPageProvider(widget.id)).product?.name,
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
    ProductDetailPageNotifier notifier,
    PriceRecord record,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.journeyDeleteRecordTitle),
        content: Text(l10n.journeyDeleteThisRecordMessage),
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

  // ---- 编辑基本信息 ----
  /// 竖条里的「⋮」动作：编辑 / 合并 / 拆分为原料 / 删除。
  Future<void> _showActionSheet(
    ProductDetailPageNotifier notifier,
    Product product,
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
              title: Text(l10n.productEditBasicInfo),
              onTap: () => Navigator.of(ctx).pop('edit'),
            ),
            ListTile(
              leading: const Icon(Icons.merge_type),
              title: Text(l10n.productMergeIntoProduct),
              onTap: () => Navigator.of(ctx).pop('merge'),
            ),
            ListTile(
              leading: const Icon(Icons.call_split),
              title: Text(l10n.productSplitToIngredient),
              onTap: () => Navigator.of(ctx).pop('split'),
            ),
            ListTile(
              leading: const Icon(Icons.library_add),
              title: Text(l10n.productCreateVariants),
              onTap: () => Navigator.of(ctx).pop('variants'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(l10n.journeyDeleteProductTitle),
              onTap: () => Navigator.of(ctx).pop('delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'edit') {
      _openEditBasicPage(notifier, product);
    } else if (action == 'merge') {
      _openMergeDialog(notifier, product);
    } else if (action == 'split') {
      _splitToIngredient(notifier, product);
    } else if (action == 'variants') {
      _createVariants(notifier, product, l10n);
    } else if (action == 'delete') {
      _confirmDelete(notifier, product);
    }
  }

  /// 创建同组变体（普通/有机/霜打菜式批量建档）：档名一行一个；
  /// 名称 = 剥规格基底 + 档名 + 源规格后缀；复制规格、不复制条码/别名；
  /// 源商品无组时以基底名建组（源商品为初始成员），变体统一挂入。
  Future<void> _createVariants(
    ProductDetailPageNotifier notifier,
    Product product,
    AppLocalizations l10n,
  ) async {
    final controller = TextEditingController();
    final names = await showAppBottomSheet<List<String>>(
      context: context,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.productCreateVariants,
                style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              l10n.productCreateVariantsHint(product.name),
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                  color: Theme.of(ctx).colorScheme.outline),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 4,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l10n.productVariantsInputLabel,
                hintText: l10n.productVariantsInputPlaceholder,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.productCreateVariantsNote,
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                  color: Theme.of(ctx).colorScheme.outline),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(l10n.commonCancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    final parsed = controller.text
                        .split('\n')
                        .map((s) => s.trim())
                        .where((s) => s.isNotEmpty)
                        .toList();
                    if (parsed.isEmpty) return;
                    Navigator.of(ctx).pop(parsed);
                  },
                  child: Text(l10n.commonSave),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (names == null || names.isEmpty || !mounted) return;
    final repo = _productRepository;
    try {
      final base = stripSpec(product.name).isNotEmpty
          ? stripSpec(product.name)
          : product.name;
      var groupId = product.specGroupId;
      if (groupId == null) {
        final group = await repo.createSpecGroup(
          name: base,
          ingredientId: product.ingredientId!,
          initialProductId: product.id,
        );
        groupId = group['id'] is int ? group['id'] as int : null;
      }
      final suffix = lastSpecSuffix(product.name);
      var created = 0;
      for (final variant in names) {
        final createdProduct = await repo.createProduct(
          name: [base, variant].join(' ') + (suffix.isEmpty ? '' : ' $suffix'),
          ingredientId: product.ingredientId!,
          specAmount: product.specAmount,
          specUnitId: product.specUnitId,
        );
        if (groupId != null) {
          await repo.setSpecGroup(createdProduct.id, groupId);
        }
        created++;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.productVariantsCreated(created))),
      );
      await notifier.load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.productCreateVariantsFailed)),
      );
    }
  }

  Future<void> _openEditBasicPage(
    ProductDetailPageNotifier notifier,
    Product product,
  ) async {
    final l10n = AppLocalizations.of(context);
    final result = await context.push<ProductFormResult>(
      '/products/${product.id}/edit',
      extra: product,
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

  Future<void> _confirmDelete(
    ProductDetailPageNotifier notifier,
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
      final review = await ProductRepository().deleteProduct(widget.id);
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
      if (review.applied) context.go('/products');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.journeyDeleteFailed)),
        );
      }
    }
  }

  // ---- 合并到关联商品 ----
  Future<void> _openMergeDialog(
    ProductDetailPageNotifier notifier,
    Product product,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ingredientId = product.ingredientId;
    if (ingredientId == null) return;
    List<Product> siblings;
    try {
      siblings = await ProductRepository()
          .listSiblingProducts(widget.id, ingredientId);
    } catch (_) {
      siblings = const [];
    }
    if (!mounted) return;
    Product? selected;
    bool merging = false;
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: Text(l10n.productMergeIntoProduct),
          content: SizedBox(
            width: double.maxFinite,
            child: siblings.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(l10n.productMergeNoSiblings),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child:
                            Text(l10n.productMergeDialogPrompt(product.name)),
                      ),
                      Flexible(
                        child: RadioGroup<int>(
                          groupValue: selected?.id,
                          onChanged: (v) => setDialogState(
                            () => selected = siblings.firstWhere(
                              (s) => s.id == v,
                            ),
                          ),
                          child: ListView(
                            shrinkWrap: true,
                            children: [
                              for (final sibling in siblings)
                                RadioListTile<int>(
                                  value: sibling.id,
                                  title: Text(sibling.name),
                                  subtitle: sibling.specGroupName != null &&
                                          sibling.specGroupName!.isNotEmpty
                                      ? Text(sibling.specGroupName!)
                                      : null,
                                ),
                            ],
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
            if (siblings.isNotEmpty)
              FilledButton(
                onPressed: selected == null || merging
                    ? null
                    : () async {
                        setDialogState(() => merging = true);
                        try {
                          final result =
                              await ProductRepository().mergeIntoProduct(
                            widget.id,
                            targetProductId: selected!.id,
                          );
                          if (dialogCtx.mounted) {
                            Navigator.of(dialogCtx).pop();
                          }
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                result.pending
                                    ? (result.message.isEmpty
                                        ? l10n.productMergeProposalSubmitted
                                        : result.message)
                                    : (result.message.isEmpty
                                        ? l10n.productMergeSuccess
                                        : result.message),
                              ),
                            ),
                          );
                          // 管理员直写：跳转到合并后的目标商品；待审：留在当前页
                          if (result.targetId != null) {
                            context.go('/products/${result.targetId}');
                          } else if (result.applied) {
                            await notifier.load(initialDays: 30);
                          }
                        } catch (_) {
                          if (dialogCtx.mounted) {
                            setDialogState(() => merging = false);
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.productMergeFailed),
                              ),
                            );
                          }
                        }
                      },
                child: Text(
                  merging ? l10n.commonSaving : l10n.commonConfirm,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---- 拆分为原料 ----
  Future<void> _splitToIngredient(
    ProductDetailPageNotifier notifier,
    Product product,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      final result = await ProductRepository().splitToIngredient(widget.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.pending
                ? (result.message.isEmpty
                    ? l10n.productSplitProposalSubmitted
                    : result.message)
                : (result.message.isEmpty
                    ? l10n.productSplitSuccess
                    : result.message),
          ),
        ),
      );
      if (result.ingredientId != null) {
        context.go('/ingredients/${result.ingredientId}');
      } else {
        await notifier.load(initialDays: 30);
      }
    } on DioException catch (e) {
      if (!mounted) return;
      // 同名冲突（409）：引导用户指定新原料名称后重试
      if (e.response?.statusCode == 409) {
        final data = e.response?.data;
        final detail = data is Map && data['detail'] is String
            ? data['detail'] as String
            : '';
        await _showSplitRenameDialog(notifier, product, detail);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.productSplitFailed)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.productSplitFailed)),
        );
      }
    }
  }

  Future<void> _showSplitRenameDialog(
    ProductDetailPageNotifier notifier,
    Product product,
    String message,
  ) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(
      text: '${product.name}${l10n.localNewNameSuffix}',
    );
    bool splitting = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: Text(l10n.productSpecifyNewIngredientName),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(message),
                ),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l10n.productNewIngredientName,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: splitting ? null : () => Navigator.of(dialogCtx).pop(),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: splitting
                  ? null
                  : () async {
                      final name = controller.text.trim();
                      if (name.isEmpty) return;
                      setDialogState(() => splitting = true);
                      try {
                        final result = await ProductRepository()
                            .splitToIngredient(widget.id, newName: name);
                        if (dialogCtx.mounted) {
                          Navigator.of(dialogCtx).pop();
                        }
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              result.pending
                                  ? (result.message.isEmpty
                                      ? l10n.productSplitProposalSubmitted
                                      : result.message)
                                  : (result.message.isEmpty
                                      ? l10n.productSplitSuccess
                                      : result.message),
                            ),
                          ),
                        );
                        if (result.ingredientId != null) {
                          context.go('/ingredients/${result.ingredientId}');
                        } else {
                          await notifier.load(initialDays: 30);
                        }
                      } catch (_) {
                        if (dialogCtx.mounted) {
                          setDialogState(() => splitting = false);
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(l10n.productSplitFailed),
                            ),
                          );
                        }
                      }
                    },
              child: Text(
                splitting ? l10n.commonSaving : l10n.commonConfirm,
              ),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }
}

// ---- 基本信息卡 ----

class _ProductBasicInfoCard extends StatelessWidget {
  final Product product;
  final VoidCallback onEdit;
  final VoidCallback? onIngredientTap;

  const _ProductBasicInfoCard({
    required this.product,
    required this.onEdit,
    this.onIngredientTap,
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
            if (product.specGroupName != null && product.specGroupName!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.inventory_2_outlined,
                            size: 16, color: theme.colorScheme.outline),
                        const SizedBox(width: 12),
                        Text(l10n.productSpecGroup,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: theme.colorScheme.outline)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            product.specGroupName!,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                    if (product.specGroupMembers.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final member in product.specGroupMembers)
                            ActionChip(
                              label: Text(member.name),
                              onPressed: member.id == product.id
                                  ? null
                                  : () => context.push('/products/${member.id}'),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            if (product.specAmount != null)
              _ProductInfoRow(
                icon: Icons.scale,
                label: l10n.productSpecAmount,
                value:
                    '${product.specAmount == product.specAmount!.roundToDouble() ? product.specAmount!.round().toString() : product.specAmount}${product.specUnitName ?? ''}',
              ),
            if (product.barcodes.isNotEmpty || (product.barcode?.isNotEmpty ?? false))
              _ProductInfoRow(
                icon: Icons.barcode_reader,
                label: l10n.productBarcode,
                value: (product.barcodes.isNotEmpty
                        ? product.barcodes
                        : [product.barcode!])
                    .join(' / '),
              ),
            if (product.ingredientName != null)
              InkWell(
                onTap: onIngredientTap,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(Icons.science_outlined,
                          size: 16, color: theme.colorScheme.outline),
                      const SizedBox(width: 12),
                      Text(l10n.productLinkedIngredient,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: theme.colorScheme.outline)),
                      const SizedBox(width: 4),
                      Text(':',
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: theme.colorScheme.outline)),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          product.ingredientName!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      Icon(DirectionalIcons.forwardArrow(context),
                          size: 14, color: Colors.grey),
                    ],
                  ),
                ),
              ),
            if (product.aliases.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.file_copy_outlined,
                        size: 16, color: theme.colorScheme.outline),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final alias in product.aliases)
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
            if (product.tags.isNotEmpty)
              _ProductInfoRow(
                icon: Icons.sell_outlined,
                label: l10n.productTags,
                value: product.tags.join(l10n.commonListSeparator),
              ),
            if (product.createdAt != null)
              _ProductInfoRow(
                icon: Icons.calendar_today_outlined,
                label: l10n.journeyCreatedAt,
                value: _fmtDateTime(product.createdAt!),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProductInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _ProductInfoRow({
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

class _ProductLatestPriceCard extends StatelessWidget {
  final LatestPriceInfo? latest;
  final List<MerchantPrice> merchantPrices;
  final bool loadingLatest;
  final bool loadingMerchants;
  final String currency;

  /// 跨地区对比（维度切换：商家 / 地区）
  final List<RegionCardData> regionCards;
  final bool loadingRegionPrices;
  final bool dimensionRegion;
  final bool hasRegionComparison;
  final ValueChanged<bool> onDimensionChanged;

  const _ProductLatestPriceCard({
    required this.latest,
    required this.merchantPrices,
    required this.loadingLatest,
    required this.loadingMerchants,
    required this.currency,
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

// ---- 价格记录卡 ----

class _ProductPriceRecordsCard extends StatelessWidget {
  final List<PriceRecord> records;
  final bool loading;
  final bool hasMore;
  final String currency;
  final VoidCallback onLoadMore;
  final VoidCallback onAdd;
  final ValueChanged<PriceRecord> onEdit;
  final ValueChanged<PriceRecord> onDelete;

  const _ProductPriceRecordsCard({
    required this.records,
    required this.loading,
    required this.hasMore,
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
                _ProductRecordRow(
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

class _ProductRecordRow extends StatelessWidget {
  final PriceRecord record;
  final String currency;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ProductRecordRow({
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
