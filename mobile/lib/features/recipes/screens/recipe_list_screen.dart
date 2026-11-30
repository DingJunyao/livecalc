import 'dart:async';
import '../../../core/layout/shell_app_bar.dart';
import '../../../shared/providers/calc_context_provider.dart';
import '../../../shared/widgets/app_bottom_sheet.dart' show showAppBottomSheet;
import '../../../shared/widgets/calc_context_menu_button.dart';
import 'package:flutter/material.dart';

import '../../../core/layout/shell_chrome.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/utils/currency_fmt.dart';
import '../../../core/i18n/app_formatters.dart' hide formatMoney;
import '../providers/recipe_provider.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../models/recipe_summary.dart';
import 'recipe_form_screen.dart';
import '../repositories/recipe_repository.dart';
import '../../../shared/widgets/error_display.dart';
import '../../../shared/widgets/empty_state.dart';

/// 菜谱分类（对齐 Web 端 FilterBar 分类选项）
const _recipeCategories = <String>[
  '荤菜',
  '素菜',
  '水产',
  '主食',
  '汤与羹',
  '早餐',
  '甜品',
  '调料',
  '半成品',
  '小食',
];

const _recipeDifficulties = <(String, String)>[
  ('simple', '简单'),
  ('easy', '简易'),
  ('medium', '中等'),
  ('hard', '困难'),
  ('expert', '专家'),
];

const _recipeSpecialConditions = <(String, String)>[
  ('has_unpriced_ingredient', '存在原料没有维护价格'),
  ('has_unnourished_ingredient', '存在原料没有维护营养成分'),
];

class RecipeListScreen extends ConsumerStatefulWidget {
  const RecipeListScreen({super.key});

  @override
  ConsumerState<RecipeListScreen> createState() => _RecipeListScreenState();
}

class _RecipeListScreenState extends ConsumerState<RecipeListScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final notifier = ref.read(recipeListProvider.notifier);
      // 同商品/原料列表：页面重建后输入框为空，provider 常驻会保留旧关键词，
      // 导致「空输入框 + 旧搜索结果」。进入页面时以空关键词为准
      // （setSearch('') 自带 400ms 防抖加载，无需再手动 loadRecipes）。
      if (ref.read(recipeListProvider).searchQuery.isNotEmpty) {
        notifier.setSearch('');
      } else {
        notifier.loadRecipes();
      }
      notifier.loadFavorites();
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
      final notifier = ref.read(recipeListProvider.notifier);
      if (notifier.canLoadMore) {
        notifier.loadRecipes(loadMore: true);
      }
    }
  }

  Future<void> _openCreate() async {
    final result = await context.push<RecipeFormResult>('/recipes/new');
    if (result?.saved != true || !mounted) return;
    ref.read(recipeListProvider.notifier).loadRecipes();
    final id = result?.recipeId;
    if (id != null && !result!.pending) {
      await context.push('/recipes/$id');
    }
  }

  @override
  Widget build(BuildContext context) {
    // 会话级临时覆盖（地区/范围/币种）变化后刷新当前页数据
    ref.listen(calcContextProvider, (_, __) {
      ref.read(recipeListProvider.notifier).loadRecipes();
    });
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final rail = context.shellRailMode;
    if (rail) {
      context.publishShellActions(
        primary: ShellAction(
          icon: Icons.add,
          label: l10n.recipeCreateTooltip,
          onPressed: _openCreate,
        ),
        actions: [
          ShellAction.custom(
            child: const CalcContextMenuButton(),
            label: l10n.calcContextTooltip,
          ),
        ],
      );
    }
    final state = ref.watch(recipeListProvider);

    return Scaffold(
      appBar: ShellAppBar(
        title: Text(l10n.recipeTitle),
        actions: rail ? const [] : const [CalcContextMenuButton()],
      ),
      floatingActionButton: rail
          ? null
          : FloatingActionButton(
              onPressed: _openCreate,
              tooltip: l10n.recipeCreateTooltip,
              child: const Icon(Icons.add),
            ),
      body: Column(
        children: [
          _buildSearchBar(theme, state),
          Expanded(child: _buildContent(theme, state)),
        ],
      ),
    );
  }

  Widget _buildSearchBar(ThemeData theme, RecipeListState state) {
    final notifier = ref.read(recipeListProvider.notifier);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: l10n.recipeSearch,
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

  Widget _buildContent(ThemeData theme, RecipeListState state) {
    final l10n = AppLocalizations.of(context);
    if (state.loading && state.recipes.isEmpty) {
      return LoadingIndicator(message: l10n.recipeLoading);
    }
    if (state.error != null && state.recipes.isEmpty) {
      return ErrorDisplay(
        message: state.error!,
        onRetry: () => ref.read(recipeListProvider.notifier).loadRecipes(),
      );
    }
    if (state.recipes.isEmpty) {
      return EmptyState(
        icon: Icons.restaurant,
        title: l10n.recipeEmptyTitle,
        subtitle: l10n.recipeEmptySubtitle,
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(recipeListProvider.notifier).loadRecipes(),
      // 用 Wrap + 固定宽度卡片：高度由内容决定，彻底消除单元格固定高度导致的溢出
      child: LayoutBuilder(
        builder: (context, constraints) {
          const padding = 12.0;
          const spacing = 12.0;
          final columns = _columnCountFor(constraints.maxWidth);
          final cardWidth =
              (constraints.maxWidth - padding * 2 - spacing * (columns - 1)) /
                  columns;
          return SizedBox(
            // 撑满横向可用宽度：否则内容不满一行时 SCSV 收缩到内容宽度，
            // 被上层居中显示（列表项不足一行时整个网格居中）
            width: double.infinity,
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(padding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.start,
                    runAlignment: WrapAlignment.start,
                    spacing: spacing,
                    runSpacing: spacing,
                    children: state.recipes.map((r) {
                      return SizedBox(
                        width: cardWidth,
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => context.push('/recipes/${r.id}'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // 图片固定高 104：一行四项（Duo 展开横屏）时
                                // 卡片变窄，4:3 随宽变化会把行高拉得过高
                                // （设计稿 Plate 03，与 Web 端栅格跨端一致）。
                                SizedBox(
                                  height: 104,
                                  child: Container(
                                    width: double.infinity,
                                    color: theme.colorScheme.primaryContainer
                                        .withValues(alpha: 0.3),
                                    child: r.imageUrl != null
                                        ? Image.network(r.imageUrl!,
                                            fit: BoxFit.cover,
                                            width: double.infinity)
                                        : Icon(Icons.restaurant,
                                            size: 48,
                                            color: theme.colorScheme.primary
                                                .withValues(alpha: 0.5)),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(r.name,
                                                style:
                                                    theme.textTheme.titleSmall,
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis),
                                          ),
                                          InkWell(
                                            onTap: () => ref
                                                .read(
                                                    recipeListProvider.notifier)
                                                .toggleFavorite(r.id),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            child: Padding(
                                              padding: const EdgeInsets.all(2),
                                              child: Icon(
                                                state.favoriteIds.contains(r.id)
                                                    ? Icons.favorite
                                                    : Icons.favorite_border,
                                                size: 18,
                                                color: state.favoriteIds
                                                        .contains(r.id)
                                                    ? theme.colorScheme.error
                                                    : theme.colorScheme.outline,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      _buildPriceCalories(
                                          theme, r, state.loadingCosts),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (state.hasMore || state.loadingMore) ...[
                    const SizedBox(height: 8),
                    Center(
                      child: state.loadingMore
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : TextButton(
                              onPressed: () => ref
                                  .read(recipeListProvider.notifier)
                                  .loadRecipes(loadMore: true),
                              child: Text(l10n.journeyLoadMore),
                            ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ), // 关闭 LayoutBuilder
    ); // 关闭 RefreshIndicator
  }

  /// 每行卡片数：对齐 Web 端栅格（xl=2/12 六列）+ Duo 展开横屏四列档
  /// （≥800，如 951×669——设计稿 Plate 03「一行四项」），其余两列。
  /// 669 宽（内屏竖屏 / web sm）两列，与 web sm=6 一致。
  int _columnCountFor(double width) {
    if (width >= 1920) return 6;
    if (width >= 1280) return 5;
    if (width >= 800) return 4; // Duo 内屏横屏（867）一行四项
    if (width >= 620) return 3; // Duo 展开竖屏（669）/ 折叠横屏（678）
    return 2;
  }

  Widget _buildPriceCalories(ThemeData theme, RecipeSummary r, bool loading) {
    final l10n = AppLocalizations.of(context);
    final servings = r.servings > 0 ? r.servings : 1;
    final hasCost = r.estimatedCost != null;
    final hasCal = r.calories != null;
    final userCurrency = ref.read(displayCurrencyProvider);
    // 价格/热量懒加载中：显示占位，避免跳变
    if (!hasCost && !hasCal) {
      return Text(
        loading ? '--' : l10n.recipeServingsCount(formatNumber(r.servings)),
        style: theme.textTheme.labelSmall
            ?.copyWith(color: theme.colorScheme.outline),
      );
    }
    final children = <Widget>[];
    if (hasCost) {
      // 口径对齐 web：卡片显示「成本/份」（总价 ÷ 份数），而非总价/份数。
      final perServing = (r.estimatedCost! / servings).round();
      children.add(
        Text(
          l10n.recipeCostPerServing(
            formatMoney(perServing, userCurrency),
          ),
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }
    if (hasCost && hasCal) {
      children.add(Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text('·',
            style: theme.textTheme.labelSmall
                ?.copyWith(color: theme.colorScheme.outline)),
      ));
    }
    if (hasCal) {
      final perServing = (r.calories! / servings).round();
      children.add(
        Text(
          l10n.recipeCaloriesPerServing(formatNumber(perServing)),
          style: theme.textTheme.labelSmall
              ?.copyWith(color: theme.colorScheme.outline),
        ),
      );
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
  }

  // ---- 筛选 ----
  void _showFilterSheet(ThemeData theme) {
    final state = ref.read(recipeListProvider);
    showAppBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _RecipeFilterSheet(
        initialCategories: state.filterCategories,
        initialDifficulties: state.filterDifficulties,
        initialIngredientIds: state.filterIngredientIds,
        initialConditions: state.filterConditions,
        initialFavoritesOnly: state.favoritesOnly,
        onApply: (categories, difficulties, ingredientIds, conditions,
            favoritesOnly) {
          ref.read(recipeListProvider.notifier).applyFilters(
                categories: categories,
                difficulties: difficulties,
                ingredientIds: ingredientIds,
                conditions: conditions,
                favoritesOnly: favoritesOnly,
              );
        },
      ),
    );
  }
}

class _RecipeFilterSheet extends ConsumerStatefulWidget {
  final List<String> initialCategories;
  final List<String> initialDifficulties;
  final List<int> initialIngredientIds;
  final List<String> initialConditions;
  final bool initialFavoritesOnly;
  final void Function(List<String>, List<String>, List<int>, List<String>, bool)
      onApply;

  const _RecipeFilterSheet({
    required this.initialCategories,
    required this.initialDifficulties,
    required this.initialIngredientIds,
    required this.initialConditions,
    required this.initialFavoritesOnly,
    required this.onApply,
  });

  @override
  ConsumerState<_RecipeFilterSheet> createState() => _RecipeFilterSheetState();
}

class _RecipeFilterSheetState extends ConsumerState<_RecipeFilterSheet> {
  final _ingredientController = TextEditingController();
  Timer? _debounce;
  late final Set<String> _categories;
  late final Set<String> _difficulties;
  late final Set<int> _ingredientIds;
  late final Set<String> _conditions;
  late bool _favoritesOnly;
  String _ingredientQuery = '';

  @override
  void initState() {
    super.initState();
    _categories = widget.initialCategories.toSet();
    _difficulties = widget.initialDifficulties.toSet();
    _ingredientIds = widget.initialIngredientIds.toSet();
    _conditions = widget.initialConditions.toSet();
    _favoritesOnly = widget.initialFavoritesOnly;
    _ingredientController.addListener(_onIngredientChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ingredientController.dispose();
    super.dispose();
  }

  void _onIngredientChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() => _ingredientQuery = _ingredientController.text.trim());
      }
    });
  }

  bool get _hasActive =>
      _categories.isNotEmpty ||
      _difficulties.isNotEmpty ||
      _ingredientIds.isNotEmpty ||
      _conditions.isNotEmpty ||
      _favoritesOnly;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final options =
        ref.watch(recipeIngredientOptionsProvider(_ingredientQuery)).value ??
            const <IngredientOption>[];
    final selectedNames = <int, String>{
      for (final id in _ingredientIds)
        id: options
            .firstWhere((o) => o.id == id,
                orElse: () => IngredientOption(
                    id: id, name: l10n.recipeIngredientFallbackName(id)))
            .name,
    };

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
                      _categories.clear();
                      _difficulties.clear();
                      _ingredientIds.clear();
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
                  Text(l10n.recipeCategory, style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in _recipeCategories)
                        FilterChip(
                          label: Text(_recipeCategoryLabel(c, l10n)),
                          selected: _categories.contains(c),
                          onSelected: (_) => setState(() {
                            if (!_categories.add(c)) {
                              _categories.remove(c);
                            }
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(l10n.recipeDifficulty,
                      style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (value, _) in _recipeDifficulties)
                        FilterChip(
                          label: Text(_recipeDifficultyLabel(value, l10n)),
                          selected: _difficulties.contains(value),
                          onSelected: (_) => setState(() {
                            if (!_difficulties.add(value)) {
                              _difficulties.remove(value);
                            }
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(l10n.recipeUsedIngredients,
                      style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _ingredientController,
                    decoration: InputDecoration(
                      hintText: l10n.recipeSearchIngredientsHint,
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  if (selectedNames.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in selectedNames.entries)
                          Chip(
                            label: Text(entry.value),
                            visualDensity: VisualDensity.compact,
                            onDeleted: () => setState(() {
                              _ingredientIds.remove(entry.key);
                            }),
                          ),
                      ],
                    ),
                  ],
                  if (options.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 180),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: options.length,
                        itemBuilder: (ctx, i) {
                          final o = options[i];
                          final selected = _ingredientIds.contains(o.id);
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              selected
                                  ? Icons.check_box
                                  : Icons.check_box_outline_blank,
                              size: 20,
                              color: selected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outline,
                            ),
                            title: Text(o.name,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            onTap: () => setState(() {
                              if (!_ingredientIds.add(o.id)) {
                                _ingredientIds.remove(o.id);
                              }
                            }),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(l10n.recipeSpecialConditions,
                      style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (value, _) in _recipeSpecialConditions)
                        FilterChip(
                          label: Text(_recipeConditionLabel(value, l10n)),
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
                    _categories.toList()..sort(),
                    _difficulties.toList()..sort(),
                    _ingredientIds.toList()..sort(),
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
}

String _recipeCategoryLabel(String category, AppLocalizations l10n) {
  return switch (category) {
    '荤菜' => l10n.recipeCategoryMeatDish,
    '素菜' => l10n.recipeCategoryVegetableDish,
    '水产' => l10n.recipeCategorySeafood,
    '主食' => l10n.recipeCategoryStaple,
    '汤与羹' || '汤与粥' => l10n.recipeCategorySoupPorridge,
    '早餐' => l10n.recipeCategoryBreakfast,
    '甜品' => l10n.recipeCategoryDessert,
    '调料' => l10n.recipeCategorySeasoning,
    '半成品' => l10n.recipeCategorySemiFinished,
    '小食' => l10n.recipeCategorySnack,
    _ => category,
  };
}

String _recipeDifficultyLabel(String difficulty, AppLocalizations l10n) {
  return switch (difficulty) {
    'simple' => l10n.recipeDifficultySimple,
    'easy' => l10n.recipeDifficultyEasy,
    'medium' => l10n.recipeDifficultyMedium,
    'hard' => l10n.recipeDifficultyHard,
    'expert' => l10n.recipeDifficultyExpert,
    _ => difficulty,
  };
}

String _recipeConditionLabel(String condition, AppLocalizations l10n) {
  return switch (condition) {
    'has_unpriced_ingredient' => l10n.recipeConditionUnpriced,
    'has_unnourished_ingredient' => l10n.recipeConditionUnnourished,
    _ => condition,
  };
}
