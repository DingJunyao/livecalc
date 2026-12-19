import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:com_a4ding_livecalc/features/products/models/product.dart';
import 'package:com_a4ding_livecalc/features/products/providers/product_provider.dart';
import 'package:com_a4ding_livecalc/features/products/repositories/product_repository.dart';
import 'package:com_a4ding_livecalc/features/products/screens/product_detail_screen.dart';
import 'package:com_a4ding_livecalc/features/products/screens/product_list_screen.dart';
import 'package:com_a4ding_livecalc/l10n/app_localizations.dart';

/// 变体批量建 + 列表规格组聚合 的回归。
class _RecordingProductRepository extends ProductRepository {
  final created = <Map<String, dynamic>>[];
  final groupCalls = <Map<String, dynamic>>[];
  final specGroupSets = <Map<String, dynamic>>[];
  int nextId = 100;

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
    created.add({
      'name': name,
      'ingredientId': ingredientId,
      'specAmount': specAmount,
      'specUnitId': specUnitId,
    });
    return Product(
      id: nextId++,
      name: name,
      ingredientId: ingredientId,
      specAmount: specAmount,
      specUnitId: specUnitId,
    );
  }

  @override
  Future<Map<String, dynamic>> createSpecGroup({
    required String name,
    required int ingredientId,
    int? initialProductId,
  }) async {
    groupCalls.add({
      'name': name,
      'ingredientId': ingredientId,
      'initialProductId': initialProductId,
    });
    return {'id': 99, 'name': name};
  }

  @override
  Future<void> setSpecGroup(int productId, int? groupId) async {
    specGroupSets.add({'productId': productId, 'groupId': groupId});
  }
}

class _StaticProductDetailNotifier extends ProductDetailPageNotifier {
  _StaticProductDetailNotifier(int id, Product product) : super(id) {
    state = ProductDetailPageState(product: product);
  }

  @override
  Future<void> load({int initialDays = 30, int? regionId}) async {}
}

class _ListGroupRepository extends ProductRepository {
  @override
  Future<ProductPage> search({
    String? search,
    int? ingredientId,
    List<int>? ingredientIds,
    List<int>? ingredientCategoryIds,
    List<String>? brands,
    List<String>? conditions,
    int skip = 0,
    int limit = 20,
    String sortBy = 'price_records',
    bool favoritesOnly = false,
    bool favoritesFirst = false,
  }) async {
    const all = [
      Product(
          id: 1,
          name: '菠菜 普通',
          specGroupId: 9,
          specGroupName: '菠菜'),
      Product(id: 2, name: '土豆', specGroupId: null, specGroupName: null),
      Product(
          id: 3,
          name: '菠菜 有机',
          specGroupId: 9,
          specGroupName: '菠菜'),
    ];
    return ProductPage(items: all, total: all.length);
  }
}

void main() {
  testWidgets('详情页动作表「创建同组变体」：无组先建组，逐个建商品并挂组（复制规格不复制条码）',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _RecordingProductRepository();
    const source = Product(
      id: 12,
      name: '菠菜 300g',
      ingredientId: 5,
      specAmount: 300,
      specUnitId: 2,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productDetailPageProvider.overrideWith(
            (ref, id) => _StaticProductDetailNotifier(id, source),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProductDetailScreen(id: 12, repository: repo),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // ⋮ 动作菜单 → 创建同组变体
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('创建同组变体'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '普通\n有机\n\n');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    // 无组 → 先建组（基底名剥规格「菠菜」，源商品为初始成员）
    expect(repo.groupCalls, hasLength(1));
    expect(repo.groupCalls[0]['name'], '菠菜');
    expect(repo.groupCalls[0]['ingredientId'], 5);
    expect(repo.groupCalls[0]['initialProductId'], 12);

    // 名称 = 基底 + 档名 + 源规格后缀；复制规格、无条码
    expect(repo.created, hasLength(2));
    expect(repo.created[0]['name'], '菠菜 普通 300g');
    expect(repo.created[0]['specAmount'], 300);
    expect(repo.created[0]['specUnitId'], 2);
    expect(repo.created[0]['barcode'], isNull);
    expect(repo.created[1]['name'], '菠菜 有机 300g');

    // 变体统一挂入组 99
    expect(repo.specGroupSets, hasLength(2));
    expect(
      repo.specGroupSets.every((c) => c['groupId'] == 99),
      isTrue,
    );
  });

  testWidgets('列表聚合开关：同组折叠为一行，展开显示各档（散件保持平铺）',
      (tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        productListProvider
            .overrideWith((ref) => ProductListNotifier(_ListGroupRepository())),
      ],
    );
    addTearDown(container.dispose);
    await container.read(productListProvider.notifier).load();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProductListScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 开聚合开关
    await tester.tap(find.byTooltip('按规格组聚合'));
    await tester.pumpAndSettle();

    // 组行只出现一次；成员行折叠不可见；散件保持平铺
    expect(find.text('菠菜'), findsOneWidget);
    expect(find.textContaining('2 个档位'), findsOneWidget);
    expect(find.text('土豆'), findsOneWidget);
    expect(find.text('菠菜 普通'), findsNothing);
    expect(find.text('菠菜 有机'), findsNothing);

    // 展开组行 → 各档可见
    await tester.tap(find.text('菠菜'));
    await tester.pumpAndSettle();
    expect(find.text('菠菜 普通'), findsOneWidget);
    expect(find.text('菠菜 有机'), findsOneWidget);
  });
}
