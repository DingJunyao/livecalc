import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/entity_unit.dart';
import '../../../shared/models/merchant_price.dart';
import '../../../shared/models/latest_price.dart';
import '../../../shared/repositories/favorites_repository.dart';
import '../../../shared/models/nutrition.dart';
import '../../../shared/utils/nutrition_basis.dart';
import '../../../shared/models/entity_pending_proposal.dart';
import '../../entities/repositories/entity_repository.dart';
import '../../nutrition/repositories/nutrition_repository.dart';
import '../../nutrition/repositories/usda_repository.dart';
import '../../profile/models/proposal.dart';
import '../../profile/repositories/profile_repository.dart';
import '../../prices/models/price_record.dart';
import '../../prices/repositories/price_repository.dart';
import '../../prices/utils/price_trend.dart';
import '../../comparison/repositories/comparison_repository.dart';
import '../../recipes/repositories/recipe_repository.dart'
    show CostHistoryPoint;
import '../models/product.dart';
import '../repositories/product_repository.dart';

const int productPageSize = 20;

class ProductListState {
  final List<Product> items;
  final bool loading;
  final bool loadingMore;
  final bool loadingDetails;
  final String? error;
  final String searchQuery;
  final int? filterIngredientId;
  final List<int> filterCategoryIds;
  final String? filterBrand;
  final List<String> conditions;
  final int total;
  final int currentPage;
  final bool hasMore;
  final Map<int, LatestPriceInfo> latestPrices;
  final Map<int, List<double>> sparklines;
  final bool favoritesOnly;
  final Set<int> favoriteIds;

  const ProductListState({
    this.items = const [],
    this.loading = false,
    this.loadingMore = false,
    this.loadingDetails = false,
    this.error,
    this.searchQuery = '',
    this.filterIngredientId,
    this.filterCategoryIds = const [],
    this.filterBrand,
    this.conditions = const [],
    this.total = 0,
    this.currentPage = 1,
    this.hasMore = true,
    this.latestPrices = const {},
    this.sparklines = const {},
    this.favoritesOnly = false,
    this.favoriteIds = const {},
  });

  ProductListState copyWith({
    List<Product>? items,
    bool? loading,
    bool? loadingMore,
    bool? loadingDetails,
    String? error,
    bool clearError = false,
    String? searchQuery,
    Object? filterIngredientId = _absent,
    List<int>? filterCategoryIds,
    Object? filterBrand = _absent,
    List<String>? conditions,
    int? total,
    int? currentPage,
    bool? hasMore,
    Map<int, LatestPriceInfo>? latestPrices,
    Map<int, List<double>>? sparklines,
    bool? favoritesOnly,
    Set<int>? favoriteIds,
  }) {
    return ProductListState(
      items: items ?? this.items,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      loadingDetails: loadingDetails ?? this.loadingDetails,
      error: clearError ? null : (error ?? this.error),
      searchQuery: searchQuery ?? this.searchQuery,
      filterIngredientId: identical(filterIngredientId, _absent)
          ? this.filterIngredientId
          : filterIngredientId as int?,
      filterCategoryIds: filterCategoryIds ?? this.filterCategoryIds,
      filterBrand: identical(filterBrand, _absent)
          ? this.filterBrand
          : filterBrand as String?,
      conditions: conditions ?? this.conditions,
      total: total ?? this.total,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      latestPrices: latestPrices ?? this.latestPrices,
      sparklines: sparklines ?? this.sparklines,
      favoritesOnly: favoritesOnly ?? this.favoritesOnly,
      favoriteIds: favoriteIds ?? this.favoriteIds,
    );
  }
}

const _absent = Object();

class ProductListNotifier extends StateNotifier<ProductListState> {
  final ProductRepository _repo;
  Timer? _debounce;
  int _requestSequence = 0;
  int _detailsSequence = 0;

  ProductListNotifier(this._repo) : super(const ProductListState());

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  int get activeFilterCount =>
      (state.filterIngredientId != null ? 1 : 0) +
      (state.filterCategoryIds.isNotEmpty ? 1 : 0) +
      (state.filterBrand != null ? 1 : 0) +
      (state.conditions.isNotEmpty ? 1 : 0);

  bool get canLoadMore => state.hasMore && !state.loading && !state.loadingMore;

  Future<void> load({bool loadMore = false}) async {
    if (loadMore && !state.hasMore) return;
    final page = loadMore ? state.currentPage + 1 : 1;
    final requestSequence = ++_requestSequence;
    state = state.copyWith(
      loading: !loadMore,
      loadingMore: loadMore,
      clearError: true,
    );
    try {
      final result = await _repo.search(
        search: state.searchQuery.isEmpty ? null : state.searchQuery,
        ingredientId: state.filterIngredientId,
        ingredientCategoryIds:
            state.filterCategoryIds.isEmpty ? null : state.filterCategoryIds,
        brands: state.filterBrand == null ? null : [state.filterBrand!],
        conditions: state.conditions.isEmpty ? null : state.conditions,
        favoritesOnly: state.favoritesOnly,
        favoritesFirst: true,
        skip: (page - 1) * productPageSize,
        limit: productPageSize,
      );
      if (!mounted || requestSequence != _requestSequence) return;
      final items = loadMore ? [...state.items, ...result.items] : result.items;
      state = state.copyWith(
        items: items,
        total: result.total,
        currentPage: page,
        hasMore: items.length < result.total,
        loading: false,
        loadingMore: false,
      );
      _loadDetails(items);
    } on Exception catch (e) {
      if (!mounted || requestSequence != _requestSequence) return;
      state = state.copyWith(
        loading: false,
        loadingMore: false,
        error: e.toString(),
      );
    }
  }

  void setSearch(String query) {
    // Drop the previous page immediately. Otherwise a failed refresh after the
    // user clears the keyword can leave stale filtered items looking like the
    // complete list.
    state = state.copyWith(
      items: const [],
      clearError: true,
      searchQuery: query,
      total: 0,
      currentPage: 1,
      hasMore: false,
    );
    _debounce?.cancel();
    if (query.isEmpty) {
      load();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () => load());
  }

  void applyFilters({
    int? ingredientId,
    List<int> categoryIds = const [],
    String? brand,
    List<String> conditions = const [],
    bool? favoritesOnly,
  }) {
    state = state.copyWith(
      filterIngredientId: ingredientId,
      filterCategoryIds: categoryIds,
      filterBrand: brand,
      conditions: conditions,
      favoritesOnly: favoritesOnly ?? state.favoritesOnly,
    );
    load();
  }

  /// 加载「我的收藏」id 集合（供列表心形状态）。
  Future<void> loadFavorites() async {
    try {
      final ids = await FavoritesRepository().fetchIds('product');
      if (!mounted) return;
      state = state.copyWith(favoriteIds: ids);
    } on Exception {
      // 收藏加载失败不影响列表
    }
  }

  /// 收藏/取消收藏（乐观更新，失败回滚）。
  Future<void> toggleFavorite(int id) async {
    final wasFav = state.favoriteIds.contains(id);
    final previous = state.favoriteIds;
    final next = Set<int>.of(previous);
    if (wasFav) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = state.copyWith(favoriteIds: next);
    try {
      final repo = FavoritesRepository();
      if (wasFav) {
        await repo.remove('product', id);
      } else {
        await repo.add('product', id);
      }
      if (state.favoritesOnly) await load();
    } on Exception {
      state = state.copyWith(favoriteIds: previous);
    }
  }

  Future<void> addProduct({
    required String name,
    required int ingredientId,
    String? brand,
    String? barcode,
    List<String> aliases = const [],
  }) async {
    await _repo.createProduct(
      name: name,
      ingredientId: ingredientId,
      brand: brand,
      barcode: barcode,
      aliases: aliases,
    );
    await load();
  }

  /// 后台逐项加载最新价与批量迷你图。
  ///
  /// 单项价格失败只跳过该项（原先 Future.wait 一个失败整轮作废，已加载
  /// 的也会停在旧一轮）；结果与已有数据合并，翻页时已加载项不丢失。
  Future<void> _loadDetails(List<Product> items) async {
    if (items.isEmpty) return;
    final detailsSequence = ++_detailsSequence;
    state = state.copyWith(loadingDetails: true);
    try {
      final basePrices = state.latestPrices;
      final baseSparklines = state.sparklines;
      final prices = await Future.wait(
        [for (final p in items) _safeLatestPrice(p.id)],
      );
      final priceMap = <int, LatestPriceInfo>{
        for (var i = 0; i < items.length; i++)
          if (prices[i] != null) items[i].id: prices[i]!,
      };
      Map<int, List<double>> sparkMap;
      try {
        sparkMap = await _repo.getSparklines(
          items.map((p) => p.id).toList(),
        );
      } on Exception {
        sparkMap = const {};
      }
      if (!mounted || detailsSequence != _detailsSequence) return;
      state = state.copyWith(
        loadingDetails: false,
        latestPrices: {...basePrices, ...priceMap},
        sparklines: {...baseSparklines, ...sparkMap},
      );
    } on Exception {
      if (!mounted || detailsSequence != _detailsSequence) return;
      state = state.copyWith(loadingDetails: false);
    }
  }

  Future<LatestPriceInfo?> _safeLatestPrice(int id) async {
    try {
      return await _repo.getLatestPrice(id);
    } on Exception {
      return null;
    }
  }
}

final productListProvider =
    StateNotifierProvider<ProductListNotifier, ProductListState>((ref) {
  return ProductListNotifier(ProductRepository());
});

final productDetailProvider =
    FutureProvider.family<Product, int>((ref, id) async {
  return ProductRepository().getProduct(id);
});

// ---------- 商品详情页聚合状态 ----------

class ProductDetailPageState {
  final Product? product;
  final LatestPriceInfo? latestPrice;
  final List<MerchantPrice> merchantPrices;
  final List<PriceRecord> records;
  final List<CostHistoryPoint> chartPoints;

  /// 真实有价格记录的本地日期（趋势图只在这些日子画点）
  final Set<String> chartRecordDays;

  /// 按商家分组的趋势序列（「综合 / 按商家」对比）
  final List<PriceMerchantSeries> merchantSeries;

  /// 跨地区对比（维度切换：商家 / 地区）
  final List<PriceRegionSeries> regionSeries;
  final List<RegionCardData> regionPriceCards;
  final bool loadingRegionPrices;
  final bool priceDimensionRegion;
  final bool loading;
  final bool loadingLatest;
  final bool loadingMerchants;
  final bool loadingRecords;
  final bool loadingChart;
  final int recordsPage;
  final bool recordsHasMore;
  final NutritionInfo? nutrition;

  /// 营养编辑器预填数据：商品**自身**的自定义营养（不含原料继承的合并值）。
  /// null = 商品没填过，编辑器走「默认七项」预填。
  final NutritionInfo? nutritionForEdit;
  final bool loadingNutrition;
  final bool savingNutrition;
  final List<EntityUnit> units;

  /// 关联原料的自定义单位：本商品没同名覆盖时继承使用（「箱 = 12 盒」里的盒）
  final List<EntityUnit> inheritedUnits;
  final List<UnmappedUnit> unmappedUnits;
  final List<EntityDensity> densities;

  /// 可作为「重量单位」的全局质量/体积单位（单位表单下拉用）
  final List<GlobalUnitOption> globalUnitOptions;
  final bool loadingUnits;
  // 生效密度（kg/m³）：自身 > 关联原料；null 表示无密度记录（UI 按水密度兜底）
  final double? effectiveDensityKgM3;
  final List<Proposal> pendingProposals;
  final Set<int> deletedUnitIds;
  final Set<int> deletedDensityIds;
  final String? error;

  const ProductDetailPageState({
    this.product,
    this.latestPrice,
    this.merchantPrices = const [],
    this.records = const [],
    this.chartPoints = const [],
    this.chartRecordDays = const {},
    this.merchantSeries = const [],
    this.regionSeries = const [],
    this.regionPriceCards = const [],
    this.loadingRegionPrices = false,
    this.priceDimensionRegion = false,
    this.loading = false,
    this.loadingLatest = false,
    this.loadingMerchants = false,
    this.loadingRecords = false,
    this.loadingChart = false,
    this.recordsPage = 1,
    this.recordsHasMore = false,
    this.nutrition,
    this.nutritionForEdit,
    this.loadingNutrition = false,
    this.savingNutrition = false,
    this.units = const [],
    this.inheritedUnits = const [],
    this.unmappedUnits = const [],
    this.densities = const [],
    this.globalUnitOptions = const [],
    this.loadingUnits = false,
    this.effectiveDensityKgM3,
    this.pendingProposals = const [],
    this.deletedUnitIds = const {},
    this.deletedDensityIds = const {},
    this.error,
  });

  ProductDetailPageState copyWith({
    Product? product,
    Object? latestPrice = _absent,
    List<MerchantPrice>? merchantPrices,
    List<PriceRecord>? records,
    List<CostHistoryPoint>? chartPoints,
    Set<String>? chartRecordDays,
    List<PriceMerchantSeries>? merchantSeries,
    List<PriceRegionSeries>? regionSeries,
    List<RegionCardData>? regionPriceCards,
    bool? loadingRegionPrices,
    bool? priceDimensionRegion,
    bool? loading,
    bool? loadingLatest,
    bool? loadingMerchants,
    bool? loadingRecords,
    bool? loadingChart,
    int? recordsPage,
    bool? recordsHasMore,
    Object? nutrition = _absent,
    Object? nutritionForEdit = _absent,
    bool? loadingNutrition,
    bool? savingNutrition,
    List<EntityUnit>? units,
    List<EntityUnit>? inheritedUnits,
    List<UnmappedUnit>? unmappedUnits,
    List<EntityDensity>? densities,
    List<GlobalUnitOption>? globalUnitOptions,
    bool? loadingUnits,
    Object? effectiveDensityKgM3 = _absent,
    List<Proposal>? pendingProposals,
    Set<int>? deletedUnitIds,
    Set<int>? deletedDensityIds,
    String? error,
    bool clearError = false,
  }) {
    return ProductDetailPageState(
      product: product ?? this.product,
      latestPrice: identical(latestPrice, _absent)
          ? this.latestPrice
          : latestPrice as LatestPriceInfo?,
      merchantPrices: merchantPrices ?? this.merchantPrices,
      records: records ?? this.records,
      chartPoints: chartPoints ?? this.chartPoints,
      chartRecordDays: chartRecordDays ?? this.chartRecordDays,
      merchantSeries: merchantSeries ?? this.merchantSeries,
      regionSeries: regionSeries ?? this.regionSeries,
      regionPriceCards: regionPriceCards ?? this.regionPriceCards,
      loadingRegionPrices: loadingRegionPrices ?? this.loadingRegionPrices,
      priceDimensionRegion: priceDimensionRegion ?? this.priceDimensionRegion,
      loading: loading ?? this.loading,
      loadingLatest: loadingLatest ?? this.loadingLatest,
      loadingMerchants: loadingMerchants ?? this.loadingMerchants,
      loadingRecords: loadingRecords ?? this.loadingRecords,
      loadingChart: loadingChart ?? this.loadingChart,
      recordsPage: recordsPage ?? this.recordsPage,
      recordsHasMore: recordsHasMore ?? this.recordsHasMore,
      nutrition: identical(nutrition, _absent)
          ? this.nutrition
          : nutrition as NutritionInfo?,
      nutritionForEdit: identical(nutritionForEdit, _absent)
          ? this.nutritionForEdit
          : nutritionForEdit as NutritionInfo?,
      loadingNutrition: loadingNutrition ?? this.loadingNutrition,
      savingNutrition: savingNutrition ?? this.savingNutrition,
      units: units ?? this.units,
      inheritedUnits: inheritedUnits ?? this.inheritedUnits,
      unmappedUnits: unmappedUnits ?? this.unmappedUnits,
      densities: densities ?? this.densities,
      globalUnitOptions: globalUnitOptions ?? this.globalUnitOptions,
      loadingUnits: loadingUnits ?? this.loadingUnits,
      effectiveDensityKgM3: identical(effectiveDensityKgM3, _absent)
          ? this.effectiveDensityKgM3
          : effectiveDensityKgM3 as double?,
      pendingProposals: pendingProposals ?? this.pendingProposals,
      deletedUnitIds: deletedUnitIds ?? this.deletedUnitIds,
      deletedDensityIds: deletedDensityIds ?? this.deletedDensityIds,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ProductDetailPageNotifier extends StateNotifier<ProductDetailPageState> {
  final ProductRepository _productRepo;
  final PriceRepository _priceRepo;
  final NutritionRepository _nutritionRepo;
  final UsdaRepository _usdaRepo;
  final EntityRepository _entityRepo;
  final ProfileRepository _proposalRepo;
  final ComparisonRepository _comparisonRepo;
  final int productId;
  int? _regionId;
  // 全局单位表缓存：质量/体积单位选项（单位表单下拉 + 显示口径）
  List<GlobalUnitOption> _weightUnitOptions = const [];
  bool _globalUnitsLoaded = false;
  // 跨地区对比：地区候选缓存（轻量，会话内重复使用）
  List<RegionCandidate> _regionCandidates = const [];

  ProductDetailPageNotifier(
    this.productId, {
    ProfileRepository? proposalRepository,
  })  : _productRepo = ProductRepository(),
        _priceRepo = PriceRepository(),
        _nutritionRepo = NutritionRepository(),
        _usdaRepo = UsdaRepository(),
        _entityRepo = EntityRepository(),
        _proposalRepo = proposalRepository ?? ProfileRepository(),
        _comparisonRepo = ComparisonRepository(),
        super(const ProductDetailPageState());

  /// 地区候选（含名称映射）；失败返回空（地区维度不可用，UI 自动隐藏切换）。
  Future<List<RegionCandidate>> _ensureRegionCandidates() async {
    if (_regionCandidates.isNotEmpty) return _regionCandidates;
    try {
      _regionCandidates = await _comparisonRepo.getRegions();
    } on Exception {
      _regionCandidates = const [];
    }
    return _regionCandidates;
  }

  String _regionNameOf(List<RegionCandidate> candidates, int rid) {
    for (final c in candidates) {
      if (c.regionId == rid) return c.displayName;
    }
    return '#$rid';
  }

  /// 切换价格维度（商家 / 地区）；首次切到地区时拉各地区价格卡。
  Future<void> setPriceDimension(bool region) async {
    if (state.priceDimensionRegion == region) return;
    state = state.copyWith(priceDimensionRegion: region);
    if (region &&
        state.regionPriceCards.isEmpty &&
        !state.loadingRegionPrices) {
      await _loadRegionPrices();
    }
  }

  Future<void> _loadRegionPrices() async {
    state = state.copyWith(loadingRegionPrices: true);
    try {
      final candidates = await _ensureRegionCandidates();
      if (candidates.isEmpty) {
        state = state
            .copyWith(regionPriceCards: const [], loadingRegionPrices: false);
        return;
      }
      final prices = await _comparisonRepo.getEntityPrices(
        entityType: 'product',
        entityIds: [productId],
        regionIds: candidates.take(3).map((r) => r.regionId).toList(),
      );
      state = state.copyWith(
        regionPriceCards: regionCardsFromEntityPrices(prices),
        loadingRegionPrices: false,
      );
    } on Exception {
      state = state.copyWith(loadingRegionPrices: false);
    }
  }

  String _startDateFor(int days) {
    if (days >= 3650) return '';
    final d = DateTime.now().subtract(Duration(days: days));
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> load({int initialDays = 30, int? regionId}) async {
    _regionId = regionId;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final product = await _productRepo.getProduct(productId);
      state = state.copyWith(product: product, loading: false);
      await Future.wait([
        _loadLatestPrice(),
        _loadMerchantPrices(),
        _loadRecords(),
        _loadChart(days: initialDays),
        _loadNutrition(),
        _loadUnits(),
      ]);
      await _loadPendingProposals();
      _applyPendingDrafts();
    } on Exception catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> setRegion(int? regionId) async {
    if (_regionId == regionId) return;
    _regionId = regionId;
    await Future.wait([_loadLatestPrice(), _loadMerchantPrices()]);
  }

  Future<void> _loadLatestPrice() async {
    state = state.copyWith(loadingLatest: true);
    try {
      final info =
          await _productRepo.getLatestPrice(productId, regionId: _regionId);
      state = state.copyWith(latestPrice: info, loadingLatest: false);
    } on Exception {
      state = state.copyWith(loadingLatest: false);
    }
  }

  Future<void> _loadMerchantPrices() async {
    state = state.copyWith(loadingMerchants: true);
    try {
      final prices = await _productRepo.getLatestPricesByMerchant(productId,
          regionId: _regionId);
      state = state.copyWith(merchantPrices: prices, loadingMerchants: false);
    } on Exception {
      state = state.copyWith(loadingMerchants: false);
    }
  }

  Future<void> _loadRecords() async {
    state = state.copyWith(loadingRecords: true);
    try {
      final result = await _priceRepo.getRecords(
        productId: productId,
        page: 1,
        pageSize: 10,
      );
      state = state.copyWith(
        records: result.records,
        recordsPage: 1,
        recordsHasMore: result.records.length < result.total,
        loadingRecords: false,
      );
    } on Exception {
      state = state.copyWith(loadingRecords: false);
    }
  }

  Future<void> loadMoreRecords() async {
    if (state.loadingRecords || !state.recordsHasMore) return;
    state = state.copyWith(loadingRecords: true);
    try {
      final next = state.recordsPage + 1;
      final result = await _priceRepo.getRecords(
        productId: productId,
        page: next,
        pageSize: 10,
      );
      state = state.copyWith(
        records: [...state.records, ...result.records],
        recordsPage: next,
        recordsHasMore:
            state.records.length + result.records.length < result.total,
        loadingRecords: false,
      );
    } on Exception {
      state = state.copyWith(loadingRecords: false);
    }
  }

  Future<void> reloadChart(int days) => _loadChart(days: days);

  Future<void> _loadPendingProposals() async {
    try {
      final proposals = await _proposalRepo.getProposals(
        status: 'pending',
        limit: 200,
      );
      state = state.copyWith(pendingProposals: proposals);
    } on Exception {
      // Draft display is supplementary and must not block official data.
    }
  }

  void _applyPendingDrafts() {
    final proposals = state.pendingProposals
        .where((proposal) => proposal.status == 'pending')
        .toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    final unitProposals = proposals
        .where((proposal) => proposal.entityType == 'entity_unit_override')
        .toList();
    final densityProposals = proposals
        .where((proposal) => proposal.entityType == 'entity_density')
        .toList();

    final deletedUnits = <int>{};
    final deletedDensities = <int>{};
    var units = state.units;
    var densities = state.densities;

    for (final proposal in unitProposals) {
      if (!_targetsProduct(proposal) && !_targetsLoadedUnit(proposal, units)) {
        continue;
      }
      if (proposal.action == 'delete') {
        final id = proposal.entityId;
        if (id != null) deletedUnits.add(id);
        units = units.where((unit) => unit.id != id).toList();
        continue;
      }
      final data = proposal.payload;
      if (proposal.action == 'create') {
        if (_payloadTargetsProduct(data) &&
            units.every(
                (unit) => unit.unitName != data['unit_name']?.toString())) {
          units = [
            ...units,
            EntityUnit(
              id: -proposal.id,
              unitName: data['unit_name']?.toString() ?? '',
              conversionFactor: _toDouble(data['conversion_factor']),
              weightPerUnit: _toDouble(data['weight_per_unit']),
              isDefault: data['is_default'] == true,
              source: 'pending',
              isPending: true,
              weightUnitId: _toInt(data['weight_unit_id']),
              weightUnitOverrideId: _toInt(data['weight_unit_override_id']),
            ),
          ];
        }
        continue;
      }
      units = [
        for (final unit in units)
          if (unit.id == proposal.entityId)
            EntityUnit(
              id: unit.id,
              unitName: data['unit_name']?.toString() ?? unit.unitName,
              conversionFactor: data.containsKey('conversion_factor')
                  ? _toDouble(data['conversion_factor'])
                  : unit.conversionFactor,
              weightPerUnit: data.containsKey('weight_per_unit')
                  ? _toDouble(data['weight_per_unit'])
                  : unit.weightPerUnit,
              isDefault: data.containsKey('is_default')
                  ? data['is_default'] == true
                  : unit.isDefault,
              source: 'pending',
              isPending: true,
              weightUnitId: data.containsKey('weight_unit_id')
                  ? _toInt(data['weight_unit_id'])
                  : unit.weightUnitId,
              weightUnitOverrideId: data.containsKey('weight_unit_override_id')
                  ? _toInt(data['weight_unit_override_id'])
                  : unit.weightUnitOverrideId,
            )
          else
            unit,
      ];
    }

    for (final proposal in densityProposals) {
      if (!_targetsProduct(proposal) &&
          !_targetsLoadedDensity(proposal, densities)) {
        continue;
      }
      if (proposal.action == 'delete') {
        final id = proposal.entityId;
        if (id != null) deletedDensities.add(id);
        densities = densities.where((density) => density.id != id).toList();
        continue;
      }
      final data = proposal.payload;
      if (proposal.action == 'create') {
        if (_payloadTargetsProduct(data)) {
          densities = [
            ...densities,
            EntityDensity(
              id: -proposal.id,
              density: _toDouble(data['density']) ?? 0,
              temperature: _toDouble(data['temperature']),
              condition: data['condition']?.toString(),
              source: 'pending',
              isPending: true,
            ),
          ];
        }
        continue;
      }
      densities = [
        for (final density in densities)
          if (density.id == proposal.entityId)
            EntityDensity(
              id: density.id,
              density: data.containsKey('density')
                  ? _toDouble(data['density']) ?? density.density
                  : density.density,
              temperature: data.containsKey('temperature')
                  ? _toDouble(data['temperature'])
                  : density.temperature,
              condition: data.containsKey('condition')
                  ? data['condition']?.toString()
                  : density.condition,
              source: 'pending',
              isPending: true,
            )
          else
            density,
      ];
    }

    state = state.copyWith(
      units: units,
      densities: densities,
      deletedUnitIds: deletedUnits,
      deletedDensityIds: deletedDensities,
    );
  }

  Future<void> _loadChart({required int days}) async {
    state = state.copyWith(loadingChart: true);
    try {
      // 地区候选先就位（地区名用于按地区序列的图例）
      final candidates = await _ensureRegionCandidates();
      final startDate = _startDateFor(days);
      var result = await _priceRepo.getRecords(
        productId: productId,
        startDate: startDate.isEmpty ? null : startDate,
        page: 1,
        pageSize: 500,
      );
      // 区间内一条记录都没有（数据整体陈旧），或区间里只有今天一条新记录、更早的
      // 记录被 start_date 挡在区间外（池里最早的记录晚于区间起点）→ 都回退全量，
      // 让 as-of 序列拿到携带起点，图表才不会只剩一个点/空白
      if (startDate.isNotEmpty &&
          needsFullPriceHistory(
            windowStartDay: startDate,
            windowRecords: result.records,
          )) {
        result = await _priceRepo.getRecords(
          productId: productId,
          page: 1,
          pageSize: 500,
        );
      }
      state = state.copyWith(
        chartPoints: buildPriceTrendPoints(
          result.records,
          useStandardQuantity: true,
          startDay: startDate.isEmpty ? null : startDate,
          backfillSparse: true,
        ),
        chartRecordDays: priceRecordDays(result.records),
        merchantSeries: buildMerchantTrendSeries(
          result.records,
          useStandardQuantity: true,
          startDay: startDate.isEmpty ? null : startDate,
          backfillSparse: true,
        ),
        // 「按地区」对比：同一批记录按 merchant_region_id 分组（同口径）
        regionSeries: buildRegionTrendSeries(
          result.records,
          regionNameOf: (rid) => _regionNameOf(candidates, rid),
          useStandardQuantity: true,
          startDay: startDate.isEmpty ? null : startDate,
          backfillSparse: true,
        ),
        loadingChart: false,
      );
    } on Exception {
      state = state.copyWith(loadingChart: false);
    }
  }

  // ---- 营养成分 ----

  Future<void> _loadNutrition() async {
    state = state.copyWith(loadingNutrition: true);
    final NutritionInfo? info;
    try {
      info = await _nutritionRepo.getProductNutrition(productId);
    } on Exception {
      state = state.copyWith(loadingNutrition: false);
      return;
    }

    await _loadPendingProposals();
    var merged = info?.mergedWithPending() ??
        _pendingManualNutrition(entityType: 'product_nutrition');
    try {
      final usda = await _loadPendingUsdaNutrition();
      if (usda != null &&
          (merged?.pendingProposal?.id ?? 0) < usda.pendingProposal!.id) {
        merged = usda;
      }
    } on Exception {
      // Official data remains visible if USDA draft enrichment fails.
    }
    state = state.copyWith(
      nutrition: merged,
      nutritionForEdit: _officialOwnNutrition(info),
      loadingNutrition: false,
    );
  }

  /// 编辑器预填数据：只取商品**自身**的自定义营养（ownNutrients），不带沿原料
  /// fallback 链继承来的合并值，也不混入待审草案 —— 与 web 端
  /// `startEditNutrition`（只读 custom_nutrition_data）同口径。商品没填时为
  /// null，编辑器自然落到「默认七项」预填。基准沿用响应的 reference 字段
  /// （后端：商品自定义 → 原料 → 100g，web 编辑器同样接受这一继承）。
  NutritionInfo? _officialOwnNutrition(NutritionInfo? info) {
    if (info == null || info.ownNutrients.isEmpty) return null;
    return NutritionInfo(
      entityId: productId,
      baseQuantity: info.baseQuantity,
      baseUnit: info.baseUnit,
      nutrients: info.ownNutrients,
    );
  }

  Future<void> refreshNutrition() => _loadNutrition();

  Future<NutritionInfo?> _loadPendingUsdaNutrition() async {
    final proposal = state.pendingProposals
        .where((item) =>
            item.entityType == 'usda_product_match' &&
            item.entityId == productId &&
            item.status == 'pending')
        .toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    if (proposal.isEmpty) return null;
    final fdcId = _toInt(proposal.last.payload['fdc_id']);
    if (fdcId == null) return null;
    final food = await _usdaRepo.getFood(fdcId);
    return NutritionInfo(
      entityId: productId,
      baseQuantity: 100,
      baseUnit: 'g',
      source: 'USDA（待审）',
      nutrients: [
        for (final nutrient in food.nutrients)
          if (nutrient.amount > 0)
            NutrientEntry(
              key: nutrient.displayName,
              label: nutrient.displayName,
              value: nutrient.amount,
              unit: nutrient.unit,
            ),
      ],
      pendingProposal: EntityPendingProposal(
        id: proposal.last.id,
        action: 'update',
        payload: proposal.last.payload,
      ),
    );
  }

  NutritionInfo? _pendingManualNutrition({
    required String entityType,
  }) {
    final proposals = state.pendingProposals
        .where((item) =>
            item.entityType == entityType &&
            item.entityId == productId &&
            item.status == 'pending' &&
            item.action == 'update')
        .toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    if (proposals.isEmpty) return null;
    final proposal = proposals.last;
    return NutritionInfo.fromPendingProposal(
      entityId: productId,
      proposal: EntityPendingProposal(
        id: proposal.id,
        action: proposal.action,
        payload: proposal.payload,
      ),
    );
  }

  Future<Object?> saveNutrition(
    List<NutrientEntry> nutrients,
    NutritionBasis basis,
  ) async {
    state = state.copyWith(savingNutrition: true);
    try {
      final shared = state.nutrition;
      final result = (shared?.specGroupId != null && !shared!.hasProductOverride)
          ? await _nutritionRepo.saveSpecGroupNutrition(
              shared.specGroupId!, nutrients, basis: basis)
          : await _nutritionRepo
              .saveProductNutrition(productId, nutrients, basis: basis);
      await _loadNutrition();
      return result;
    } finally {
      state = state.copyWith(savingNutrition: false);
    }
  }

  Future<Object?> clearNutrition() async {
    state = state.copyWith(savingNutrition: true);
    try {
      final shared = state.nutrition;
      final result = (shared?.specGroupId != null && !shared!.hasProductOverride)
          ? await _nutritionRepo.clearSpecGroupNutrition(shared.specGroupId!)
          : await _nutritionRepo.clearProductNutrition(productId);
      await _loadNutrition();
      return result;
    } finally {
      state = state.copyWith(savingNutrition: false);
    }
  }

  // ---- 单位与密度 ----

  Future<void> _loadUnits() async {
    state = state.copyWith(loadingUnits: true);
    try {
      await _ensureGlobalUnits();
      final units = await _entityRepo.listUnits('product', productId);
      final inherited = await _loadInheritedUnits();
      final unmapped =
          await _entityRepo.listUnmappedUnits('product', productId);
      final densities = await _entityRepo.listDensities('product', productId);
      state = state.copyWith(
        units: units,
        inheritedUnits: inherited,
        unmappedUnits: unmapped,
        densities: densities,
        globalUnitOptions: _weightUnitOptions,
        effectiveDensityKgM3: await _computeEffectiveDensity(densities),
        loadingUnits: false,
      );
    } on Exception {
      state = state.copyWith(loadingUnits: false);
    }
  }

  /// 关联原料的自定义单位（继承用）：本商品没有同名覆盖时可在下拉里选用。
  Future<List<EntityUnit>> _loadInheritedUnits() async {
    final ingredientId = state.product?.ingredientId;
    if (ingredientId == null) return const [];
    try {
      return await _entityRepo.listUnits('ingredient', ingredientId);
    } on Exception {
      return const [];
    }
  }

  /// 拉取全局单位表（一次），缓存质量/体积单位选项。
  Future<void> _ensureGlobalUnits() async {
    if (_globalUnitsLoaded) return;
    try {
      final units = await _entityRepo.listGlobalUnits();
      _weightUnitOptions = [
        for (final u in units)
          if (u['unit_type'] == 'mass' || u['unit_type'] == 'volume')
            GlobalUnitOption.fromJson(u),
      ];
    } on Exception {
      // 拉取失败保持空列表：单位下拉只剩「默认（按克）」
    } finally {
      _globalUnitsLoaded = true;
    }
  }

  /// 生效密度（kg/m³）：自身 > 关联原料（与后端 get_density 链一致）；
  /// 无记录返回 null（UI 按水密度 1000 兜底）。
  Future<double?> _computeEffectiveDensity(List<EntityDensity> own) async {
    for (final d in own) {
      if (d.density > 0) return d.density;
    }
    final ingredientId = state.product?.ingredientId;
    if (ingredientId != null) {
      try {
        final ingDensities =
            await _entityRepo.listDensities('ingredient', ingredientId);
        for (final d in ingDensities) {
          if (d.density > 0) return d.density;
        }
      } on Exception {
        // 忽略：保持 null
      }
    }
    return null;
  }

  Future<void> _refreshUnitsAndPendingDrafts() async {
    await _loadUnits();
    await _loadPendingProposals();
    _applyPendingDrafts();
  }

  bool _targetsProduct(Proposal proposal) =>
      _payloadTargetsProduct(proposal.payload) ||
      _payloadTargetsProduct(proposal.snapshot);

  bool _payloadTargetsProduct(Map<String, dynamic> data) =>
      data['entity_type']?.toString() == 'product' &&
      _toInt(data['entity_id']) == productId;

  bool _targetsLoadedUnit(Proposal proposal, List<EntityUnit> units) =>
      proposal.entityId != null &&
      !proposal.payload.containsKey('entity_id') &&
      units.any((unit) => unit.id == proposal.entityId);

  bool _targetsLoadedDensity(
    Proposal proposal,
    List<EntityDensity> densities,
  ) =>
      proposal.entityId != null &&
      !proposal.payload.containsKey('entity_id') &&
      densities.any((density) => density.id == proposal.entityId);

  /// 新增自定义单位；[weightUnitId]（全局单位）与 [weightUnitOverrideId]
  /// （本实体另一个自定义单位）互斥，都为空表示按克。
  Future<Object?> addUnit({
    required String unitName,
    double? conversionFactor,
    double? weightPerUnit,
    int? weightUnitId,
    int? weightUnitOverrideId,
    bool isDefault = false,
    bool isAdmin = true,
  }) async {
    await _ensureGlobalUnits();
    final result = await _entityRepo.createUnit(
      'product',
      productId,
      unitName: unitName,
      conversionFactor: conversionFactor,
      weightPerUnit: weightPerUnit,
      weightUnitId: weightUnitId,
      weightUnitOverrideId: weightUnitOverrideId,
      isDefault: isDefault,
      isAdmin: isAdmin,
    );
    await _refreshUnitsAndPendingDrafts();
    return result;
  }

  Future<Object?> updateUnit(
    int unitId, {
    String? unitName,
    double? conversionFactor,
    double? weightPerUnit,
    int? weightUnitId,
    int? weightUnitOverrideId,
    bool? isDefault,
    bool isAdmin = true,
  }) async {
    await _ensureGlobalUnits();
    final result = await _entityRepo.updateUnit(
      'product',
      productId,
      unitId,
      unitName: unitName,
      conversionFactor: conversionFactor,
      weightPerUnit: weightPerUnit,
      weightUnitId: weightUnitId,
      weightUnitOverrideId: weightUnitOverrideId,
      isDefault: isDefault,
      isAdmin: isAdmin,
    );
    await _refreshUnitsAndPendingDrafts();
    return result;
  }

  Future<Object?> deleteUnit(int unitId) async {
    final result = await _entityRepo.deleteUnit('product', productId, unitId);
    await _refreshUnitsAndPendingDrafts();
    return result;
  }

  Future<Object?> quickAddUnmappedUnit(
    UnmappedUnit unit, {
    bool isAdmin = true,
  }) async {
    final result = await _entityRepo.createUnit(
      'product',
      productId,
      unitName: unit.unitName,
      weightPerUnit: 100,
      isAdmin: isAdmin,
    );
    await _refreshUnitsAndPendingDrafts();
    return result;
  }

  Future<Object?> addDensity({
    required double density,
    String? condition,
    bool isAdmin = true,
  }) async {
    final result = await _entityRepo.upsertDensity(
      'product',
      productId,
      density: density,
      condition: condition,
      isAdmin: isAdmin,
    );
    await _refreshUnitsAndPendingDrafts();
    return result;
  }

  Future<Object?> deleteDensity(int densityId) async {
    final result =
        await _entityRepo.deleteDensity('product', productId, densityId);
    await _refreshUnitsAndPendingDrafts();
    return result;
  }

  Future<void> addRecord({
    required double price,
    required double quantity,
    required String unit,
    int? merchantId,
  }) async {
    await _priceRepo.createRecord(
      productId: productId,
      price: price,
      quantity: quantity,
      unit: unit,
      merchantId: merchantId,
    );
    await _refreshAfterRecordChange();
  }

  Future<void> updateRecord(
    int recordId, {
    required double price,
    required double quantity,
    required String unit,
    int? merchantId,
    int? productId,
    String recordType = 'purchase',
    DateTime? recordedAt,
    String? notes,
    String currency = 'CNY',
  }) async {
    await _priceRepo.updateRecord(
      recordId,
      price: price,
      quantity: quantity,
      unit: unit,
      merchantId: merchantId,
      productId: productId,
      recordType: recordType,
      recordedAt: recordedAt,
      notes: notes,
      currency: currency,
    );
    await _refreshAfterRecordChange();
  }

  Future<void> deleteRecord(int recordId) async {
    await _priceRepo.deleteRecord(recordId);
    await _refreshAfterRecordChange();
  }

  Future<void> _refreshAfterRecordChange() async {
    await Future.wait([
      _loadLatestPrice(),
      _loadMerchantPrices(),
      _loadRecords(),
      _loadChart(days: 30),
    ]);
  }
}

final productDetailPageProvider = StateNotifierProvider.autoDispose
    .family<ProductDetailPageNotifier, ProductDetailPageState, int>(
  (ref, id) => ProductDetailPageNotifier(id),
);

int? _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

double? _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '');
}
