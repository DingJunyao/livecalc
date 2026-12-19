import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:com_a4ding_livecalc/features/ingredients/models/ingredient.dart';
import 'package:com_a4ding_livecalc/features/ingredients/repositories/ingredient_repository.dart';
import 'package:com_a4ding_livecalc/features/products/models/barcode_lookup.dart';
import 'package:com_a4ding_livecalc/features/products/models/product.dart';
import 'package:com_a4ding_livecalc/features/products/repositories/product_repository.dart';
import 'package:com_a4ding_livecalc/features/products/screens/product_form_screen.dart';
import 'package:com_a4ding_livecalc/features/nutrition/models/usda_models.dart';
import 'package:com_a4ding_livecalc/features/prices/providers/price_provider.dart';
import 'package:com_a4ding_livecalc/features/prices/repositories/price_repository.dart';
import 'package:com_a4ding_livecalc/l10n/app_localizations.dart';
import 'package:com_a4ding_livecalc/shared/widgets/alias_tags_field.dart';
import 'package:com_a4ding_livecalc/shared/widgets/loading_overlay.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class _FakeProductRepository extends ProductRepository {
  _FakeProductRepository(this.existing);

  final Product existing;
  String? lastCreatedName;
  int? lastCreatedIngredientId;
  List<String>? lastCreatedAliases;
  String? lastName;
  List<String>? lastAliases;
  List<String>? lastTags;
  MyWeightInfo myWeight = const MyWeightInfo(
    productId: 0,
    effectiveWeight: 50,
    globalWeight: 50,
    source: 'global',
  );
  int? lastSetMyWeight;
  int deleteMyWeightCalls = 0;

  @override
  Future<Product> getProduct(int id) async => existing;

  @override
  Future<MyWeightInfo> getMyWeight(int productId) async => myWeight;

  @override
  Future<void> setMyWeight(int productId, int weight) async {
    lastSetMyWeight = weight;
  }

  @override
  Future<void> deleteMyWeight(int productId) async {
    deleteMyWeightCalls += 1;
  }

  @override
  Future<Product> createProduct({
    required String name,
    required int ingredientId,
    String? brand,
    String? barcode,
    List<String> aliases = const [],
    List<String> tags = const [],
    double? specAmount,
    int? specUnitId,
  }) async {
    lastCreatedName = name;
    lastCreatedIngredientId = ingredientId;
    lastCreatedAliases = aliases;
    return Product(id: 1, name: name);
  }

  @override
  Future<ProductMutationResult> updateProduct(
    int id, {
    required bool isAdmin,
    String? name,
    int? ingredientId,
    String? brand,
    String? barcode,
    List<String>? aliases,
    List<String>? tags,
    double? specAmount,
    int? specUnitId,
    bool includeSpec = false,
  }) async {
    lastName = name;
    lastAliases = aliases;
    lastTags = tags;
    return ProductMutationResult(
      product: existing,
      review: const MutationReviewResult(
        applied: true,
        pending: false,
        message: '',
        raw: {},
      ),
    );
  }
}

class _ScanLookupRepository extends ProductRepository {
  _ScanLookupRepository(this.completer);

  final Completer<BarcodeLookupResult> completer;

  @override
  Future<BarcodeLookupResult> lookupBarcode(String barcode) {
    return completer.future;
  }
}

/// 记录 loadRecords 调用次数（改名后应恰好刷新一次）。
class _FakePriceListNotifier extends PriceListNotifier {
  _FakePriceListNotifier() : super(PriceRepository());

  int loadRecordsCalls = 0;

  @override
  Future<void> loadRecords({bool loadMore = false}) async {
    loadRecordsCalls++;
  }
}

class _FakeIngredientRepository extends IngredientRepository {
  _FakeIngredientRepository(this.items);

  final List<Ingredient> items;
  String? lastSearch;

  @override
  Future<IngredientPage> search({
    String? search,
    List<int>? categoryIds,
    List<String>? conditions,
    int skip = 0,
    int limit = 20,
    String sortBy = 'price_records',
    bool favoritesOnly = false,
    bool favoritesFirst = false,
  }) async {
    lastSearch = search;
    final q = (search ?? '').trim().toLowerCase();
    final filtered = items
        .where((i) => q.isEmpty || i.name.toLowerCase().contains(q))
        .toList();
    return IngredientPage(items: filtered, total: filtered.length);
  }
}

void main() {
  Future<void> useTallViewport(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('新增商品是全屏页面，别名不再按分隔符拆分', (tester) async {
    await useTallViewport(tester);
    const ingredient = Ingredient(id: 8, name: '面粉');
    final repo = _FakeProductRepository(const Product(id: 0, name: ''));
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProductFormScreen(
                fixedIngredient: ingredient,
                repository: repo,
              ),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    )));

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.widgetWithText(AppBar, 'Add product'), findsOneWidget);
    expect(find.text('面粉'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Product name *'),
      '高筋粉',
    );
    await tester.drag(find.byType(ListView), const Offset(0, -320));
    await tester.pump();
    // 表单新增了「自定义单位 / 营养信息」区块，列表更长：先滚到别名输入可见再点
    final aliasesField = find.widgetWithText(TextField, 'Aliases');
    await tester.ensureVisible(aliasesField);
    await tester.pumpAndSettle();
    await tester.enterText(aliasesField, '面包粉, 高粉');
    final addAliasButton = find.descendant(
      of: find.byType(AliasTagsField),
      matching: find.byIcon(Icons.add),
    );
    await tester.ensureVisible(addAliasButton);
    await tester.pumpAndSettle();
    await tester.tap(addAliasButton);
    await tester.pump();
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repo.lastCreatedName, '高筋粉');
    expect(repo.lastCreatedAliases, ['面包粉, 高粉']);
  });

  testWidgets('编辑商品加载现有数据并保留含空格别名', (tester) async {
    await useTallViewport(tester);
    final repo = _FakeProductRepository(const Product(
      id: 12,
      name: '低筋粉',
      ingredientId: 8,
      ingredientName: '面粉',
      aliases: ['蛋糕粉'],
      tags: ['烘焙'],
    ));
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ProductFormScreen(
        product: const Product(id: 12, name: '低筋粉'),
        repository: repo,
      ),
    )));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Edit product'), findsOneWidget);
    expect(find.text('蛋糕粉'), findsOneWidget);
    expect(find.text('烘焙'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Aliases'),
      '低 粉',
    );
    await tester.tap(
      find
          .descendant(
            of: find.byType(AliasTagsField),
            matching: find.byIcon(Icons.add),
          )
          .first,
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repo.lastName, '低筋粉');
    expect(repo.lastAliases, ['蛋糕粉', '低 粉']);
    expect(repo.lastTags, ['烘焙']);
  });

  testWidgets('扫码后查询商品信息期间显示加载覆盖层', (tester) async {
    await useTallViewport(tester);
    final lookupCompleter = Completer<BarcodeLookupResult>();
    final repo = _ScanLookupRepository(lookupCompleter);
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ProductFormScreen(
        fixedIngredient: const Ingredient(id: 8, name: '面粉'),
        repository: repo,
        scanner: (_) async => '6901234567890',
      ),
    )));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byIcon(Icons.barcode_reader));
    await tester.tap(find.byIcon(Icons.barcode_reader));
    await tester.pump();

    // 查询进行中：显示加载覆盖层
    expect(find.byType(LoadingOverlay), findsOneWidget);
    expect(find.text('Looking up product information...'), findsOneWidget);

    // 查询完成：覆盖层消失
    lookupCompleter.complete(
      const BarcodeLookupResult(found: false, hasEnabledProviders: true),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LoadingOverlay), findsNothing);
  });

  testWidgets('扫码命中已建档商品：提示已存在且不回填名称/品牌', (tester) async {
    // 本库命中的条码后端返回 has_enabled_providers=false，旧实现直接静默返回；
    // 且该条码已属于别的商品，回填名称会让保存撞「条码已存在」。
    await useTallViewport(tester);
    final lookupCompleter = Completer<BarcodeLookupResult>();
    final repo = _ScanLookupRepository(lookupCompleter);
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ProductFormScreen(
        fixedIngredient: const Ingredient(id: 8, name: '面粉'),
        repository: repo,
        scanner: (_) async => '6907992500942',
      ),
    )));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byIcon(Icons.barcode_reader));
    await tester.tap(find.byIcon(Icons.barcode_reader));
    await tester.pump();

    lookupCompleter.complete(
      const BarcodeLookupResult(
        found: true,
        source: 'local',
        product: BarcodeLookupProduct(
          id: 1030,
          name: '伊利枕装纯牛奶 240mL',
          barcode: '6907992500942',
        ),
        hasEnabledProviders: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'This barcode already belongs to "伊利枕装纯牛奶 240mL", no need to create it again.',
      ),
      findsOneWidget,
    );
    // ensureVisible(条码按钮) 把表单滚下去了；表单变长后顶部的商品名称会被
    // ListView 懒构建回收，先滚回顶部再取字段（断言内容不变）。
    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await tester.pumpAndSettle();
    final nameField = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Product name *'),
    );
    expect(nameField.controller?.text, isEmpty);
  });

  testWidgets('关联原料为下拉带输入，可搜索并选择一项', (tester) async {
    await useTallViewport(tester);
    final repo = _FakeProductRepository(const Product(id: 0, name: ''));
    final ingredientRepo = _FakeIngredientRepository(const [
      Ingredient(id: 1, name: '面粉', category: '谷物'),
      Ingredient(id: 2, name: '砂糖', category: '调味'),
    ]);
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ProductFormScreen(
        repository: repo,
        ingredientRepository: ingredientRepo,
      ),
    )));
    await tester.pumpAndSettle();

    // 下拉带输入：非 tag/Chip 形式
    final ingredientField = find.widgetWithText(
        TextField, 'Search and select a linked ingredient *');
    expect(ingredientField, findsOneWidget);
    expect(find.byType(Chip), findsNothing);

    await tester.enterText(ingredientField, '面');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(ingredientRepo.lastSearch, '面');
    expect(find.text('面粉'), findsWidgets);
    expect(find.text('砂糖'), findsNothing);

    // 从下拉中选择一项
    await tester.tap(find.text('面粉').last);
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(ingredientField);
    expect(field.controller?.text, '面粉');
    expect(find.byType(Chip), findsNothing);

    // 保存携带选中的 ingredientId
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Product name *'),
      '高筋粉',
    );
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repo.lastCreatedName, '高筋粉');
    expect(repo.lastCreatedIngredientId, 1);
  });

  testWidgets('编辑页提供我的权重覆盖开关并随保存提交', (tester) async {
    await useTallViewport(tester);
    final repo = _FakeProductRepository(const Product(
      id: 12,
      name: '低筋粉',
      ingredientId: 8,
      ingredientName: '面粉',
    ))
      ..myWeight = const MyWeightInfo(
        productId: 12,
        effectiveWeight: 70,
        globalWeight: 50,
        overrideWeight: 70,
        source: 'override',
      );
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ProductFormScreen(
        product: const Product(id: 12, name: '低筋粉'),
        repository: repo,
      ),
    )));
    await tester.pumpAndSettle();

    // 滚动到表单底部，让「我的权重覆盖」区块完成构建
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pump();

    // 已有覆盖：开关初始为开，显示覆盖值 70 与全局默认 50
    final switchTile = find.widgetWithText(
      SwitchListTile,
      'Override global weight (only affects me)',
    );
    expect(switchTile, findsOneWidget);
    expect(tester.widget<SwitchListTile>(switchTile).value, isTrue);
    expect(find.text('70'), findsOneWidget);
    expect(find.textContaining('50'), findsWidgets);

    // 关闭开关后保存：提交删除覆盖（回退全局）
    await tester.tap(switchTile);
    await tester.pump();
    expect(find.byType(Slider), findsNothing);
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repo.lastSetMyWeight, isNull);
    expect(repo.deleteMyWeightCalls, 1);
  });

  testWidgets('编辑商品改名后刷新价格列表（恰好一次 loadRecords）', (tester) async {
    await useTallViewport(tester);
    final repo = _FakeProductRepository(const Product(
      id: 12,
      name: '低筋粉',
      ingredientId: 8,
      ingredientName: '面粉',
    ));
    final priceList = _FakePriceListNotifier();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        priceListProvider.overrideWith((ref) => priceList),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProductFormScreen(
          product: const Product(id: 12, name: '低筋粉'),
          repository: repo,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Product name *'),
      '高筋粉',
    );
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repo.lastName, '高筋粉');
    expect(priceList.loadRecordsCalls, 1);
  });

  testWidgets('编辑商品未改名不刷新价格列表', (tester) async {
    await useTallViewport(tester);
    final repo = _FakeProductRepository(const Product(
      id: 12,
      name: '低筋粉',
      ingredientId: 8,
      ingredientName: '面粉',
    ));
    final priceList = _FakePriceListNotifier();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        priceListProvider.overrideWith((ref) => priceList),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProductFormScreen(
          product: const Product(id: 12, name: '低筋粉'),
          repository: repo,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // 只改条码，名字保持原样
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Barcode'),
      '6901234567890',
    );
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repo.lastName, '低筋粉');
    expect(priceList.loadRecordsCalls, 0);
  });

  testWidgets('新增商品保存不刷新价格列表', (tester) async {
    await useTallViewport(tester);
    final repo = _FakeProductRepository(const Product(id: 0, name: ''));
    final priceList = _FakePriceListNotifier();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        priceListProvider.overrideWith((ref) => priceList),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProductFormScreen(
          fixedIngredient: const Ingredient(id: 8, name: '面粉'),
          repository: repo,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Product name *'),
      '高筋粉',
    );
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repo.lastCreatedName, '高筋粉');
    expect(priceList.loadRecordsCalls, 0);
  });

  testWidgets('新增态扫码 prefill 不算「写过信息」，返回不弹确认', (tester) async {
    await useTallViewport(tester);
    const ingredient = Ingredient(id: 8, name: '面粉');
    final repo = _FakeProductRepository(const Product(id: 0, name: ''));
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProductFormScreen(
                fixedIngredient: ingredient,
                repository: repo,
                prefill: const ProductFormPrefill(barcode: '6901234567890'),
              ),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    )));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('新增态写过名称后返回弹放弃确认', (tester) async {
    await useTallViewport(tester);
    const ingredient = Ingredient(id: 8, name: '面粉');
    final repo = _FakeProductRepository(const Product(id: 0, name: ''));
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProductFormScreen(
                fixedIngredient: ingredient,
                repository: repo,
              ),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    )));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Product name *'),
      '高筋粉',
    );
    await tester.pump();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Discard unsaved changes?'), findsOneWidget);

    await tester.tap(find.text('Discard and exit'));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('保存失败透出后端 detail（SnackBar，不再用页底内联文字）',
      (tester) async {
    await useTallViewport(tester);
    const ingredient = Ingredient(id: 8, name: '面粉');
    final repo = _FailingProductRepository(
      DioException(
        requestOptions: RequestOptions(path: '/products/entity'),
        type: DioExceptionType.badResponse,
        response: Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: '/products/entity'),
          statusCode: 400,
          data: {'detail': '条码已存在'},
        ),
      ),
    );
    await tester.pumpWidget(_formLauncher(ingredient, repo));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Product name *'),
      '高筋粉',
    );
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('条码已存在'), findsOneWidget,
        reason: '后端给得出具体原因时直接展示，别只剩笼统的「保存失败」');
    expect(find.text('Save failed. Try again.'), findsNothing);
  });

  testWidgets('保存失败无后端 detail 时落回通用文案', (tester) async {
    await useTallViewport(tester);
    const ingredient = Ingredient(id: 8, name: '面粉');
    final repo = _FailingProductRepository(
      DioException(
        requestOptions: RequestOptions(path: '/products/entity'),
        type: DioExceptionType.connectionError,
      ),
    );
    await tester.pumpWidget(_formLauncher(ingredient, repo));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Product name *'),
      '高筋粉',
    );
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Save failed. Try again.'), findsOneWidget);
  });

  testWidgets('新增态把条码追加给相似商品后结束流程并带回旧商品', (tester) async {
    await useTallViewport(tester);
    const ingredient = Ingredient(id: 8, name: '面粉');
    final repo = _SimilarProductRepository(
      const Product(id: 7, name: '旧商品', ingredientId: 8),
    )..similarRows = [
        {
          'id': 7,
          'name': '旧商品',
          'ingredient_id': 8,
          'barcodes': <String>['111'],
          'spec_group_id': null,
          'spec_group_name': null,
          'score': 0.98,
          'reasons': <String>['same_name'],
          'actions': <String>['append_barcode', 'open'],
        },
      ];
    ProductFormResult? result;
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result = await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ProductFormScreen(
                  fixedIngredient: ingredient,
                  repository: repo,
                  prefill: const ProductFormPrefill(barcode: '6901234567890'),
                ),
              ),
            );
          },
          child: const Text('Open'),
        ),
      ),
    )));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Product name *'),
      '高筋粉',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    // 相似商品区块在表单最底部：先滚到底（ListView 只 materialize 视口附近的子项）
    await tester.drag(find.byType(ListView), const Offset(0, -2400));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Append barcode'));
    await tester.tap(find.text('Append barcode'));
    await tester.pumpAndSettle();

    expect(repo.appended, hasLength(1));
    expect(repo.appended.first.$1, 7);
    expect(repo.appended.first.$2, '6901234567890');
    // 新增流程到此结束：表单退出，旧商品带回给调用方（记价页会据此回填）
    expect(find.text('Open'), findsOneWidget);
    expect(result?.saved, isTrue);
    expect(result?.product?.id, 7);
    expect(result?.product?.name, '旧商品');
  });

  testWidgets('相似商品建组先问名称，可用自定义名称创建', (tester) async {
    await useTallViewport(tester);
    const ingredient = Ingredient(id: 8, name: '面粉');
    final repo = _SimilarProductRepository(
      const Product(id: 7, name: '旧商品', ingredientId: 8),
    )..similarRows = [
        {
          'id': 7,
          'name': '旧商品',
          'ingredient_id': 8,
          'barcodes': <String>[],
          'spec_group_id': null,
          'spec_group_name': null,
          'score': 0.98,
          'reasons': <String>['same_name'],
          'actions': <String>['join_group', 'open'],
        },
      ];
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProductFormScreen(
                fixedIngredient: ingredient,
                repository: repo,
              ),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    )));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Product name *'),
      '高筋粉',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    // 相似商品区块在表单最底部：先滚到底再点（子项滚进视口才 materialize）
    await tester.drag(find.byType(ListView), const Offset(0, -2400));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Join group'));
    await tester.tap(find.text('Join group'));
    await tester.pumpAndSettle();

    // 名称对话框预填对方商品名，可改
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Spec group name'),
      '我的规格',
    );
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(repo.createdGroup?['name'], '我的规格');
    expect(repo.createdGroup?['ingredient_id'], 8);
    expect(repo.createdGroup?['initial_product_id'], 7);
    expect(find.text('Spec group created'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('编辑态把条码追加给相似商品后留在本页且条码移出表单', (tester) async {
    await useTallViewport(tester);
    final repo = _SimilarProductRepository(
      const Product(id: 7, name: '旧商品', ingredientId: 8),
    )..similarRows = [
        {
          'id': 7,
          'name': '旧商品',
          'ingredient_id': 8,
          'barcodes': <String>[],
          'spec_group_id': null,
          'spec_group_name': null,
          'score': 0.98,
          'reasons': <String>['same_name'],
          'actions': <String>['append_barcode', 'open'],
        },
      ];
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ProductFormScreen(
        product: const Product(id: 12, name: '低筋粉', barcodes: ['AAA']),
        repository: repo,
      ),
    )));
    await tester.pumpAndSettle();

    // 编辑态相似列表不自动加载：改一下名称触发
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Product name *'),
      '低筋粉 2',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    // 新输入的条码还没有归属：追加给相似商品
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Barcode'),
      'BBB',
    );
    // 相似商品区块在表单最底部：先滚到底再点（子项滚进视口才 materialize）
    await tester.drag(find.byType(ListView), const Offset(0, -2400));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Append barcode'));
    await tester.tap(find.text('Append barcode'));
    await tester.pumpAndSettle();

    expect(repo.appended, hasLength(1));
    expect(repo.appended.first.$1, 7);
    expect(repo.appended.first.$2, 'BBB');
    // 编辑态不退出（未保存修改还在），条码已从当前表单移走
    expect(find.widgetWithText(AppBar, 'Edit product'), findsOneWidget);
    expect(find.text('BBB'), findsNothing);
  });
}

/// 相似商品场景：findSimilar 返回固定行；addBarcode / createSpecGroup 记录入参。
class _SimilarProductRepository extends _FakeProductRepository {
  _SimilarProductRepository(super.existing);

  List<Map<String, dynamic>> similarRows = const [];
  final List<(int, String)> appended = [];
  Map<String, dynamic>? createdGroup;

  @override
  Future<List<Map<String, dynamic>>> findSimilar({
    String? name,
    int? ingredientId,
    String? barcode,
    int? excludeProductId,
  }) async =>
      similarRows;

  @override
  Future<void> addBarcode(int productId, String barcode) async {
    appended.add((productId, barcode));
  }

  @override
  Future<List<Map<String, dynamic>>> listSpecGroups(int ingredientId) async =>
      [if (createdGroup != null) createdGroup!];

  @override
  Future<Map<String, dynamic>> createSpecGroup({
    required String name,
    required int ingredientId,
    int? initialProductId,
  }) async {
    createdGroup = {
      'id': 55,
      'name': name,
      'ingredient_id': ingredientId,
      'initial_product_id': initialProductId,
    };
    return createdGroup!;
  }
}

/// 复用本文件的启动器样式：表单挂在导航栈上，固定关联原料省去下拉选择。
Widget _formLauncher(Ingredient ingredient, ProductRepository repo) {
  return ProviderScope(
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProductFormScreen(
                fixedIngredient: ingredient,
                repository: repo,
              ),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    ),
  );
}

/// createProduct 必定抛错的仓库：模拟后端 4xx/网络错误。
class _FailingProductRepository extends ProductRepository {
  _FailingProductRepository(this.error);

  final Object error;

  @override
  Future<Product> createProduct({
    required String name,
    required int ingredientId,
    String? brand,
    String? barcode,
    List<String> aliases = const [],
    List<String> tags = const [],
    double? specAmount,
    int? specUnitId,
  }) async {
    throw error;
  }
}
