import 'package:flutter/material.dart';

import '../../../core/layout/shell_app_bar.dart';
import '../../../core/layout/shell_chrome.dart';
import '../../../shared/providers/calc_context_provider.dart';
import '../../../shared/widgets/app_bottom_sheet.dart' show showAppBottomSheet;
import '../../../shared/widgets/calc_context_menu_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/models/latest_price.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/error_display.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/sparkline.dart';
import '../../../shared/utils/currency_fmt.dart';
import '../../../core/i18n/app_formatters.dart' hide formatMoney;
import '../../ingredients/models/ingredient.dart';
import '../../ingredients/providers/ingredient_provider.dart';
import '../../merchants/providers/merchant_provider.dart';
import '../../prices/screens/price_record_form_screen.dart';
import '../repositories/product_repository.dart';
import '../models/product.dart';
import '../screens/product_form_screen.dart' show ProductFormResult;
import '../providers/product_provider.dart';
import '../../../l10n/app_localizations.dart';

const _productConditions = <String>[
  'no_price',
  'no_recent_price',
  'single_price',
  'single_merchant',
];

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key});

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  // 按规格组聚合（默认平铺）：仅对当前页数据分组，组行展开显示本页命中的档位
  bool _aggregateByGroup = false;
  final Set<int> _expandedGroups = {};
  List<String> _brandOptions = const [];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final notifier = ref.read(productListProvider.notifier);
      // 输入框随页面重建总是空的，而 productListProvider 是全局常驻的。
      // 若上次离开时搜索词还留在 state 里，会出现「空输入框 + 旧搜索结果」，
      // 且之后刷新仍带旧关键词（空关键词也拿不到全部商品）。
      // 进入页面时以空关键词为准：setSearch('') 会清空并触发一次全量加载。
      if (ref.read(productListProvider).searchQuery.isNotEmpty) {
        notifier.setSearch('');
      } else {
        notifier.load();
      }
      notifier.loadFavorites();
      _loadBrands();
      final merchants = ref.read(merchantListProvider);
      if (merchants.items.isEmpty && !merchants.loading) {
        ref.read(merchantListProvider.notifier).load();
      }
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadBrands() async {
    try {
      final result = await ProductRepository().search(
        sortBy: 'created_at',
        limit: 1000,
      );
      final brands = result.items
          .map((p) => p.brand)
          .whereType<String>()
          .where((b) => b.trim().isNotEmpty)
          .toSet()
          .toList()
        ..sort();
      if (mounted) setState(() => _brandOptions = brands);
    } catch (_) {
      // 品牌选项加载失败不阻塞列表
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final notifier = ref.read(productListProvider.notifier);
      if (notifier.canLoadMore) {
        notifier.load(loadMore: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // 会话级临时覆盖（地区/范围/币种）变化后刷新当前页数据
    ref.listen(calcContextProvider, (_, __) {
      ref.read(productListProvider.notifier).load();
    });
    final theme = Theme.of(context);
    final rail = context.shellRailMode;
    if (rail) {
      context.publishShellActions(
        primary: ShellAction(
          icon: Icons.add,
          label: l10n.commonAdd,
          onPressed: () => _openAddForm(),
        ),
        actions: [
          ShellAction(
            icon: Icons.inventory_2_outlined,
            label: l10n.productSpecGroupManage,
            onPressed: () => context.push('/products/spec-groups'),
          ),
          ShellAction.custom(
            child: const CalcContextMenuButton(),
            label: l10n.calcContextTooltip,
          ),
        ],
      );
    }
    final state = ref.watch(productListProvider);
    return Scaffold(
      appBar: ShellAppBar(
        title: Text(l10n.productTitle),
        // 宽底栏下一级目的地（Duo 展开竖屏 / 折叠横屏）不需要返回键。
        leading: context.shellTabRoot ? null : const AppBackButton(),
        // 刷新走 body 的下拉刷新，AppBar 不放刷新按钮，给标题留宽度。
        actions: [
          IconButton(
            icon: const Icon(Icons.inventory_2_outlined),
            tooltip: l10n.productSpecGroupManage,
            onPressed: () => context.push('/products/spec-groups'),
          ),
          const CalcContextMenuButton(),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(theme, state),
          Expanded(child: _buildBody(theme, state)),
        ],
      ),
      floatingActionButton: rail
          ? null
          : FloatingActionButton(
              onPressed: () => _openAddForm(),
              child: const Icon(Icons.add),
            ),
    );
  }

  /// 列表项（或加载更多）——单列与多列共用。
  Widget _buildItem(
    BuildContext ctx,
    int i,
    List<Product> items,
    ProductListState state,
  ) {
    final l10n = AppLocalizations.of(context);
    if (i >= items.length) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: state.loadingMore
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : TextButton(
                  onPressed: () => ref
                      .read(productListProvider.notifier)
                      .load(loadMore: true),
                  child: Text(l10n.journeyLoadMore),
                ),
        ),
      );
    }
    return _ProductCard(
      item: items[i],
      latest: state.latestPrices[items[i].id],
      sparkline: state.sparklines[items[i].id],
      onTap: () => context.push('/products/${items[i].id}'),
      onQuickPrice: () => _quickPrice(items[i]),
      isFavorite: state.favoriteIds.contains(items[i].id),
      onToggleFavorite: () =>
          ref.read(productListProvider.notifier).toggleFavorite(
                items[i].id,
              ),
      userCurrency: ref.read(displayCurrencyProvider),
    );
  }

  Widget _buildSearchBar(ThemeData theme, ProductListState state) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(productListProvider.notifier);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: l10n.productSearch,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          notifier.setSearch('');
                          setState(() {});
                        },
                      )
                    : null,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (v) {
                notifier.setSearch(v);
                setState(() {});
              },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 48,
            child: IconButton.filledTonal(
              icon: Icon(_aggregateByGroup
                  ? Icons.account_tree
                  : Icons.account_tree_outlined),
              tooltip: l10n.productsAggregateByGroup,
              onPressed: () => setState(() {
                _aggregateByGroup = !_aggregateByGroup;
                _expandedGroups.clear();
              }),
              style: _aggregateByGroup
                  ? IconButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 48,
            child: Badge(
              isLabelVisible: notifier.activeFilterCount > 0,
              label: Text(formatNumber(notifier.activeFilterCount)),
              child: IconButton.filledTonal(
                icon: const Icon(Icons.tune),
                tooltip: l10n.journeyFilters,
                onPressed: () => _showFilterSheet(theme),
                style: notifier.activeFilterCount > 0
                    ? IconButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(ThemeData theme, ProductListState state) {
    final l10n = AppLocalizations.of(context);
    if (state.loading && state.items.isEmpty) {
      return LoadingIndicator(message: l10n.commonLoading);
    }
    if (state.error != null && state.items.isEmpty) {
      return ErrorDisplay(
        message: state.error!,
        onRetry: () => ref.read(productListProvider.notifier).load(),
      );
    }
    if (state.items.isEmpty) {
      return EmptyState(
        icon: Icons.inventory_2,
        title: l10n.productEmptyTitle,
        subtitle: l10n.productEmptySubtitle,
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.read(productListProvider.notifier).load(),
      child: LayoutBuilder(builder: (context, constraints) {
        // 展开态（≥620）列表改多列：Duo 展开竖屏/折叠横屏两列、内屏横屏三列。
        final columns = constraints.maxWidth >= 1100
            ? 3
            : (constraints.maxWidth >= 620 ? 2 : 1);
        final items = state.items;
        if (_aggregateByGroup) {
          return _buildAggregateList(items, state);
        }
        if (columns <= 1) {
          return ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            itemCount: items.length + (state.hasMore ? 1 : 0),
            itemBuilder: (ctx, i) => _buildItem(ctx, i, items, state),
          );
        }
        final rowCount = (items.length + columns - 1) ~/ columns;
        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          itemCount: rowCount + (state.hasMore ? 1 : 0),
          itemBuilder: (ctx, row) {
            if (row >= rowCount) {
              return _buildItem(ctx, items.length, items, state);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var col = 0; col < columns; col++) ...[
                  if (col > 0) const SizedBox(width: 8),
                  Expanded(
                    child: row * columns + col < items.length
                        ? _buildItem(ctx, row * columns + col, items, state)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            );
          },
        );
      }),
    );
  }

  /// 聚合视图：当前页数据按规格组分组（组可能跨页，组行显示本页命中的档位）。
  /// 成员行复用 [_buildItem]（保留记价/收藏与原索引语义），末尾保留加载更多行；
  /// 继续沿用 [_scrollController]，滚动到底触发的加载更多不受影响。
  Widget _buildAggregateList(List<Product> items, ProductListState state) {
    final l10n = AppLocalizations.of(context);
    final display = <_AggregateRow>[];
    final seen = <int, _AggregateRow>{};
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final gid = item.specGroupId;
      final gname = item.specGroupName;
      if (gid != null && (gname?.isNotEmpty ?? false)) {
        final row = seen.putIfAbsent(gid, () {
          final r = _AggregateRow.group(gid, gname!);
          display.add(r);
          return r;
        });
        row.indexes.add(i);
      } else {
        display.add(_AggregateRow.single(i));
      }
    }
    final children = <Widget>[];
    for (final row in display) {
      if (!row.isGroup) {
        children.add(_buildItem(context, row.index, items, state));
        continue;
      }
      final expanded = _expandedGroups.contains(row.groupId);
      children.add(ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
          foregroundColor: Theme.of(context).colorScheme.onTertiaryContainer,
          child: const Icon(Icons.account_tree_outlined, size: 20),
        ),
        title: Text(row.groupName),
        subtitle:
            Text(l10n.productsGroupVariantsCount(row.indexes.length)),
        trailing: Icon(expanded ? Icons.expand_less : Icons.expand_more),
        onTap: () => setState(() {
          final gid = row.groupId;
          if (gid == null) return;
          if (!_expandedGroups.remove(gid)) {
            _expandedGroups.add(gid);
          }
        }),
      ));
      if (expanded) {
        for (final i in row.indexes) {
          children.add(_buildItem(context, i, items, state));
        }
      }
    }
    if (state.hasMore) {
      children.add(_buildItem(context, items.length, items, state));
    }
    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      children: children,
    );
  }

  Future<void> _quickPrice(Product item) async {
    if (!mounted) return;
    final saved = await context.push<bool>(
      '/prices/record',
      extra: PriceRecordFormPrefill(
        product: item,
        lockProduct: true,
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(AppLocalizations.of(context).productPriceRecorded)),
      );
      ref.read(productListProvider.notifier).load();
    }
  }

  void _showFilterSheet(ThemeData theme) {
    final state = ref.read(productListProvider);
    showAppBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _ProductFilterSheet(
        initialIngredientId: state.filterIngredientId,
        initialCategoryIds: state.filterCategoryIds,
        initialBrand: state.filterBrand,
        initialConditions: state.conditions,
        initialFavoritesOnly: state.favoritesOnly,
        brandOptions: _brandOptions,
        onApply: (ingredientId, categoryIds, brand, conditions, favoritesOnly) {
          ref.read(productListProvider.notifier).applyFilters(
                ingredientId: ingredientId,
                categoryIds: categoryIds,
                brand: brand,
                conditions: conditions,
                favoritesOnly: favoritesOnly,
              );
        },
      ),
    );
  }

  Future<void> _openAddForm() async {
    final added = await context.push<ProductFormResult>('/products/new');
    if (added?.saved == true && mounted) {
      ref.read(productListProvider.notifier).load();
    }
  }
}

class _ProductCard extends ConsumerWidget {
  final Product item;
  final LatestPriceInfo? latest;
  final List<double>? sparkline;
  final VoidCallback onTap;
  final VoidCallback onQuickPrice;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final String userCurrency;

  const _ProductCard({
    required this.item,
    required this.latest,
    required this.sparkline,
    required this.onTap,
    required this.onQuickPrice,
    required this.isFavorite,
    required this.onToggleFavorite,
    this.userCurrency = 'CNY',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final price = latest?.price ?? item.latestPrice;
    final unit = latest?.unit ?? item.unit;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                foregroundColor: theme.colorScheme.onPrimaryContainer,
                radius: 20,
                child: Text(
                  item.name.isNotEmpty ? item.name.characters.first : '?',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.specGroupName ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                        ),
                        if (item.ingredientName != null) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              item.ingredientName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                        if (price != null) ...[
                          const Spacer(),
                          Text(
                            '${formatMoney(price, userCurrency)}'
                            '${unit == null ? '' : ' / $unit'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.tertiary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ],
                    ),
                    // 别名 chips（与 web 商品卡一致）：只展示前 2 个，避免撑高行。
                    if (item.aliases.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 4,
                        runSpacing: 2,
                        children: [
                          for (final alias in item.aliases.take(2))
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.secondaryContainer
                                    .withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                alias,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSecondaryContainer,
                                ),
                              ),
                            ),
                          if (item.aliases.length > 2)
                            Text(
                              '+${item.aliases.length - 2}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (sparkline != null && sparkline!.length >= 2) ...[
                Sparkline(
                  data: sparkline!,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 4),
              ],
              IconButton(
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? theme.colorScheme.error : null,
                ),
                tooltip: isFavorite ? l10n.favoritesRemove : l10n.favoritesAdd,
                visualDensity: VisualDensity.compact,
                onPressed: onToggleFavorite,
              ),
              // 列表不再提供「记价」入口与尾部箭头：点卡片进详情即可。
            ],
          ),
        ),
      ),
    );
  }
}

// ---- 筛选 ----

class _ProductFilterSheet extends ConsumerStatefulWidget {
  final int? initialIngredientId;
  final List<int> initialCategoryIds;
  final String? initialBrand;
  final List<String> initialConditions;
  final bool initialFavoritesOnly;
  final List<String> brandOptions;
  final void Function(int?, List<int>, String?, List<String>, bool) onApply;

  const _ProductFilterSheet({
    required this.initialIngredientId,
    required this.initialCategoryIds,
    required this.initialBrand,
    required this.initialConditions,
    required this.initialFavoritesOnly,
    required this.brandOptions,
    required this.onApply,
  });

  @override
  ConsumerState<_ProductFilterSheet> createState() =>
      _ProductFilterSheetState();
}

class _ProductFilterSheetState extends ConsumerState<_ProductFilterSheet> {
  late int? _ingredientId;
  late Set<int> _categoryIds;
  late String? _brand;
  late Set<String> _conditions;
  late bool _favoritesOnly;

  @override
  void initState() {
    super.initState();
    _ingredientId = widget.initialIngredientId;
    _categoryIds = widget.initialCategoryIds.toSet();
    _brand = widget.initialBrand;
    _conditions = widget.initialConditions.toSet();
    _favoritesOnly = widget.initialFavoritesOnly;
  }

  bool get _hasActive =>
      _ingredientId != null ||
      _categoryIds.isNotEmpty ||
      _brand != null ||
      _conditions.isNotEmpty ||
      _favoritesOnly;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final ingredients =
        ref.watch(ingredientOptionsProvider).value ?? const <Ingredient>[];
    final categories =
        ref.watch(ingredientCategoriesProvider).value ?? const [];
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 8, 8),
            child: Row(
              children: [
                Text(l10n.journeyFilters,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const Spacer(),
                if (_hasActive)
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _ingredientId = null;
                      _categoryIds.clear();
                      _brand = null;
                      _conditions.clear();
                      _favoritesOnly = false;
                    }),
                    icon: const Icon(Icons.clear_all, size: 18),
                    label: Text(l10n.journeyClear),
                  ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.favoritesOnlyFilter),
                    value: _favoritesOnly,
                    onChanged: (v) => setState(() => _favoritesOnly = v),
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.productLinkedIngredient,
                      style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int?>(
                    initialValue: _ingredientId,
                    isExpanded: true,
                    decoration: _fieldDecoration(),
                    hint: Text(l10n.productAllIngredients),
                    items: [
                      DropdownMenuItem<int?>(
                        value: null,
                        child: Text(l10n.productAllIngredients),
                      ),
                      for (final i in ingredients)
                        DropdownMenuItem<int?>(
                            value: i.id, child: Text(i.name)),
                    ],
                    onChanged: (v) => setState(() => _ingredientId = v),
                  ),
                  const SizedBox(height: 20),
                  Text(l10n.productIngredientCategory,
                      style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  if (categories.isEmpty)
                    Text(l10n.ingredientNoCategories,
                        style: theme.textTheme.bodySmall)
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in categories)
                          FilterChip(
                            label: Text(c.localizedDisplayName(l10n)),
                            selected: _categoryIds.contains(c.id),
                            onSelected: (_) => setState(() {
                              if (!_categoryIds.add(c.id)) {
                                _categoryIds.remove(c.id);
                              }
                            }),
                          ),
                      ],
                    ),
                  const SizedBox(height: 20),
                  Text(l10n.productSpecialConditions,
                      style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final value in _productConditions)
                        FilterChip(
                          label: Text(_conditionLabel(value, l10n)),
                          selected: _conditions.contains(value),
                          onSelected: (_) => setState(() {
                            if (!_conditions.add(value)) {
                              _conditions.remove(value);
                            }
                          }),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  widget.onApply(
                    _ingredientId,
                    _categoryIds.toList()..sort(),
                    null,
                    _conditions.toList()..sort(),
                    _favoritesOnly,
                  );
                  Navigator.of(context).pop();
                },
                child: Text(l10n.journeyConfirm),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration() => InputDecoration(
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  String _conditionLabel(String value, AppLocalizations l10n) =>
      switch (value) {
        'no_price' => l10n.ingredientConditionNoPrice,
        'no_recent_price' => l10n.productConditionNoRecentPrice,
        'single_price' => l10n.ingredientConditionSinglePrice,
        'single_merchant' => l10n.ingredientConditionSingleMerchant,
        _ => value,
      };
}

/// 聚合视图的一行：要么是一个规格组（indexes 为组内成员在 items 里的原索引），
/// 要么是散件（index 为原索引）。
class _AggregateRow {
  final bool isGroup;
  final int? groupId;
  final String groupName;
  final int index;
  final List<int> indexes;

  _AggregateRow._({
    required this.isGroup,
    this.groupId,
    this.groupName = '',
    this.index = -1,
    List<int>? indexes,
  })  : indexes = indexes ?? const [];

  factory _AggregateRow.group(int groupId, String groupName) =>
      _AggregateRow._(isGroup: true, groupId: groupId, groupName: groupName, indexes: []);

  factory _AggregateRow.single(int index) =>
      _AggregateRow._(isGroup: false, index: index);
}
