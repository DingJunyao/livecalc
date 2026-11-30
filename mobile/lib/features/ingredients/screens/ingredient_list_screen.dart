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
import '../../merchants/providers/merchant_provider.dart';
import '../../prices/screens/price_record_form_screen.dart';
import '../../products/repositories/product_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../models/ingredient.dart';
import 'ingredient_form_screen.dart' show IngredientFormResult;
import '../providers/ingredient_provider.dart';

const _specialConditions = <String>[
  'no_price',
  'no_recent_price',
  'no_nutrition',
  'single_price',
  'single_merchant',
  'no_recipe',
  'no_product',
];

class IngredientListScreen extends ConsumerStatefulWidget {
  const IngredientListScreen({super.key});

  @override
  ConsumerState<IngredientListScreen> createState() =>
      _IngredientListScreenState();
}

class _IngredientListScreenState extends ConsumerState<IngredientListScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final notifier = ref.read(ingredientListProvider.notifier);
      // 同商品列表：输入框随页面重建总是空的，但 provider 常驻。
      // state 里残留的上次关键词会造成「空输入框 + 旧搜索结果」。
      if (ref.read(ingredientListProvider).searchQuery.isNotEmpty) {
        notifier.setSearch('');
      } else {
        notifier.load();
      }
      notifier.loadFavorites();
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

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final notifier = ref.read(ingredientListProvider.notifier);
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
      ref.read(ingredientListProvider.notifier).load();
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
          ShellAction.custom(
            child: const CalcContextMenuButton(),
            label: l10n.calcContextTooltip,
          ),
        ],
      );
    }
    final state = ref.watch(ingredientListProvider);
    return Scaffold(
      appBar: ShellAppBar(
        title: Text(l10n.ingredientTitle),
        // 宽底栏下一级目的地（Duo 展开竖屏 / 折叠横屏）不需要返回键。
        leading: context.shellTabRoot ? null : const AppBackButton(),
        // 刷新走 body 的下拉刷新，AppBar 不放刷新按钮，给标题留宽度。
        actions: const [
          CalcContextMenuButton(),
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
              onPressed: _openAddForm,
              child: const Icon(Icons.add),
            ),
    );
  }

  Widget _buildSearchBar(ThemeData theme, IngredientListState state) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(ingredientListProvider.notifier);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: l10n.ingredientSearch,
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

  Widget _buildBody(ThemeData theme, IngredientListState state) {
    final l10n = AppLocalizations.of(context);
    if (state.loading && state.items.isEmpty) {
      return LoadingIndicator(message: l10n.commonLoading);
    }
    if (state.error != null && state.items.isEmpty) {
      return ErrorDisplay(
        message: state.error!,
        onRetry: () => ref.read(ingredientListProvider.notifier).load(),
      );
    }
    if (state.items.isEmpty) {
      return EmptyState(
        icon: Icons.science,
        title: l10n.ingredientEmptyTitle,
        subtitle: l10n.ingredientEmptySubtitle,
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.read(ingredientListProvider.notifier).load(),
      child: LayoutBuilder(builder: (context, constraints) {
        // 展开态（≥620）单行列表改多列：Duo 展开竖屏/折叠横屏两列、
        // 内屏横屏三列；手机竖屏保持单列。
        final columns = constraints.maxWidth >= 1100
            ? 3
            : (constraints.maxWidth >= 620 ? 2 : 1);
        final items = state.items;
        if (columns <= 1) {
          return ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            itemCount: items.length + (state.hasMore ? 1 : 0),
            itemBuilder: (ctx, i) => _buildItem(ctx, i, items, state, ref),
          );
        }
        final rowCount = (items.length + columns - 1) ~/ columns;
        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          itemCount: rowCount + (state.hasMore ? 1 : 0),
          itemBuilder: (ctx, row) {
            if (row >= rowCount) {
              return _buildItem(ctx, items.length, items, state, ref);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var col = 0; col < columns; col++) ...[
                  if (col > 0) const SizedBox(width: 8),
                  Expanded(
                    child: row * columns + col < items.length
                        ? _buildItem(
                            ctx, row * columns + col, items, state, ref)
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

  /// 列表项（或加载更多）——单列与多列共用。
  Widget _buildItem(
    BuildContext ctx,
    int i,
    List<Ingredient> items,
    IngredientListState state,
    WidgetRef ref,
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
                      .read(ingredientListProvider.notifier)
                      .load(loadMore: true),
                  child: Text(l10n.journeyLoadMore),
                ),
        ),
      );
    }
    return _IngredientCard(
      item: items[i],
      latest: state.latestPrices[items[i].id],
      sparkline: state.sparklines[items[i].id],
      onTap: () => context.push('/ingredients/${items[i].id}'),
      onQuickPrice: () => _quickPrice(items[i]),
      isFavorite: state.favoriteIds.contains(items[i].id),
      onToggleFavorite: () =>
          ref.read(ingredientListProvider.notifier).toggleFavorite(items[i].id),
      userCurrency: ref.read(displayCurrencyProvider),
    );
  }

  // ---- 快捷记价 ----
  Future<void> _quickPrice(Ingredient item) async {
    final l10n = AppLocalizations.of(context);
    try {
      final result = await ProductRepository().search(
        ingredientId: item.id,
        limit: 50,
      );
      if (result.items.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.ingredientNoLinkedProducts)),
          );
        }
        return;
      }
      final products = result.items;
      final matched = products.firstWhere(
        (p) => p.name == item.name,
        orElse: () => products.first,
      );
      if (!mounted) return;
      final saved = await context.push<bool>(
        '/prices/record',
        extra: PriceRecordFormPrefill(
          product: matched,
          ingredientId: item.id,
        ),
      );
      if (saved == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.ingredientPriceRecorded)),
        );
        ref.read(ingredientListProvider.notifier).load();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.ingredientRecordPriceFailed)),
        );
      }
    }
  }

  // ---- 筛选 ----
  void _showFilterSheet(ThemeData theme) {
    final state = ref.read(ingredientListProvider);
    showAppBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _IngredientFilterSheet(
        initialCategoryIds: state.filterCategoryIds,
        initialConditions: state.conditions,
        initialFavoritesOnly: state.favoritesOnly,
        onApply: (categoryIds, conditions, favoritesOnly) {
          ref.read(ingredientListProvider.notifier).applyFilters(
                categoryIds: categoryIds,
                conditions: conditions,
                favoritesOnly: favoritesOnly,
              );
        },
      ),
    );
  }

  // ---- 添加原料 ----
  Future<void> _openAddForm() async {
    final saved = await context.push<IngredientFormResult>('/ingredients/new');
    if (saved?.saved == true && mounted) {
      ref.read(ingredientListProvider.notifier).load();
    }
  }
}

class _IngredientCard extends ConsumerWidget {
  final Ingredient item;
  final LatestPriceInfo? latest;
  final List<double>? sparkline;
  final VoidCallback onTap;
  final VoidCallback onQuickPrice;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final String userCurrency;

  const _IngredientCard({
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
    final categories = ref.watch(ingredientCategoriesProvider).valueOrNull;
    final matchedCategory = categories?.where(
      (category) => category.id == item.categoryId,
    );
    final category = matchedCategory?.firstOrNull?.localizedDisplayName(l10n) ??
        item.category;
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
                backgroundColor: theme.colorScheme.secondaryContainer,
                foregroundColor: theme.colorScheme.onSecondaryContainer,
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
                        if (item.category != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: theme.colorScheme.outlineVariant,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              category!,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (price != null)
                          Flexible(
                            child: Text(
                              '${formatMoney(price, userCurrency)}'
                              '${unit == null ? '' : ' / $unit'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.tertiary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (sparkline != null && sparkline!.length >= 2) ...[
                Sparkline(data: sparkline!),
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

class _IngredientFilterSheet extends ConsumerStatefulWidget {
  final List<int> initialCategoryIds;
  final List<String> initialConditions;
  final bool initialFavoritesOnly;
  final void Function(List<int>, List<String>, bool) onApply;

  const _IngredientFilterSheet({
    required this.initialCategoryIds,
    required this.initialConditions,
    required this.initialFavoritesOnly,
    required this.onApply,
  });

  @override
  ConsumerState<_IngredientFilterSheet> createState() =>
      _IngredientFilterSheetState();
}

class _IngredientFilterSheetState
    extends ConsumerState<_IngredientFilterSheet> {
  late final Set<int> _categoryIds;
  late final Set<String> _conditions;
  late bool _favoritesOnly;

  @override
  void initState() {
    super.initState();
    _categoryIds = widget.initialCategoryIds.toSet();
    _conditions = widget.initialConditions.toSet();
    _favoritesOnly = widget.initialFavoritesOnly;
  }

  bool get _hasActive =>
      _categoryIds.isNotEmpty || _conditions.isNotEmpty || _favoritesOnly;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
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
                      _categoryIds.clear();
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
                  Text(l10n.ingredientCategory,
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
                  Text(l10n.ingredientSpecialConditions,
                      style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final value in _specialConditions)
                        FilterChip(
                          label: Text(
                            _conditionLabel(value, l10n),
                          ),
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
                    _categoryIds.toList()..sort(),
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

  String _conditionLabel(String value, AppLocalizations l10n) =>
      switch (value) {
        'no_price' => l10n.ingredientConditionNoPrice,
        'no_recent_price' => l10n.ingredientConditionNoRecentPrice,
        'no_nutrition' => l10n.ingredientConditionNoNutrition,
        'single_price' => l10n.ingredientConditionSinglePrice,
        'single_merchant' => l10n.ingredientConditionSingleMerchant,
        'no_recipe' => l10n.ingredientConditionNoRecipe,
        'no_product' => l10n.ingredientConditionNoProduct,
        _ => value,
      };
}
