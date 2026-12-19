import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:com_a4ding_livecalc/features/merchants/repositories/merchant_repository.dart';
import 'package:com_a4ding_livecalc/core/api/api_client.dart';
import 'package:com_a4ding_livecalc/features/prices/repositories/price_repository.dart';
import 'package:com_a4ding_livecalc/l10n/app_localizations.dart';
import 'package:com_a4ding_livecalc/shared/models/entity_unit.dart';
import 'package:com_a4ding_livecalc/shared/models/merchant_price.dart';
import 'package:com_a4ding_livecalc/shared/models/nutrition.dart';
import 'package:com_a4ding_livecalc/shared/screens/nutrition_edit_screen.dart';
import 'package:com_a4ding_livecalc/shared/screens/price_record_edit_screen.dart';
import 'package:com_a4ding_livecalc/shared/widgets/alias_tags_field.dart';
import 'package:com_a4ding_livecalc/shared/widgets/calc_context_menu_button.dart';
import 'package:com_a4ding_livecalc/shared/widgets/empty_state.dart';
import 'package:com_a4ding_livecalc/shared/widgets/entity_units_card.dart';
import 'package:com_a4ding_livecalc/shared/widgets/error_display.dart';
import 'package:com_a4ding_livecalc/shared/widgets/loading_indicator.dart';
import 'package:com_a4ding_livecalc/shared/widgets/loading_overlay.dart';
import 'package:com_a4ding_livecalc/shared/widgets/merchant_price_list.dart';
import 'package:com_a4ding_livecalc/shared/widgets/nutrition_card.dart';
import 'package:com_a4ding_livecalc/shared/widgets/pending_change_banner.dart';
import 'package:com_a4ding_livecalc/shared/widgets/region_select_field.dart';
import '../helpers/fake_nutrition_label_scan_repository.dart';

class _MockMerchantRepository extends Mock implements MerchantRepository {}

class _OfflinePriceRepository extends PriceRepository {
  @override
  ApiClient get client => throw StateError('Offline localized widget test');
}

class _CurrencyCatalogAdapter implements HttpClientAdapter {
  final List<Map<String, dynamic>> currencies;
  final List<Map<String, dynamic>> regions;

  const _CurrencyCatalogAdapter({
    required this.currencies,
    required this.regions,
  });

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.endsWith('/currencies')) {
      return _jsonResponse(currencies);
    }
    if (options.path.endsWith('/regions')) {
      return _jsonResponse(regions);
    }
    throw StateError('Unexpected catalog path: ${options.path}');
  }

  ResponseBody _jsonResponse(Object data) => ResponseBody.fromString(
        jsonEncode(data),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  void close({bool force = false}) {}
}

void main() {
  Future<void> pumpLocalized(
    WidgetTester tester,
    Locale locale,
    Widget child, {
    Size size = const Size(800, 1200),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        ),
      ),
    );
    await tester.pump();
  }

  void installCurrencyCatalog({
    List<Map<String, dynamic>> currencies = const [],
    List<Map<String, dynamic>> regions = const [],
  }) {
    ApiClient.instance.updateBaseUrl('https://example.test');
    const storageChannel =
        MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (_) async => null);
    final dio = ApiClient.instance.dio;
    final originalAdapter = dio.httpClientAdapter;
    dio.httpClientAdapter = _CurrencyCatalogAdapter(
      currencies: currencies,
      regions: regions,
    );
    addTearDown(() => dio.httpClientAdapter = originalAdapter);
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, null));
  }

  testWidgets('common shared states localize English interface labels',
      (tester) async {
    const locale = Locale('en', 'US');
    await pumpLocalized(tester, locale, const LoadingIndicator());
    expect(find.text('Loading...'), findsOneWidget);

    await pumpLocalized(
      tester,
      locale,
      const Stack(children: [LoadingOverlay()]),
    );
    expect(find.text('Loading...'), findsOneWidget);

    await pumpLocalized(
      tester,
      locale,
      ErrorDisplay(message: 'Server response', onRetry: () {}),
    );
    expect(find.text('Server response'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    await pumpLocalized(
      tester,
      locale,
      const EmptyState(icon: Icons.inbox_outlined, title: ''),
    );
    expect(find.text('Nothing here yet'), findsOneWidget);

    await pumpLocalized(
      tester,
      locale,
      const PendingChangeBanner(
        modifications: {'Server field'},
        deletions: {'Server unit'},
      ),
    );
    expect(
      find.text('Pending review: edit Server field, delete Server unit'),
      findsOneWidget,
    );
  });

  testWidgets('common shared states localize Arabic interface labels',
      (tester) async {
    const locale = Locale('ar');
    await pumpLocalized(tester, locale, const LoadingIndicator());
    expect(find.text('جارٍ التحميل…'), findsOneWidget);

    await pumpLocalized(
      tester,
      locale,
      const Stack(children: [LoadingOverlay()]),
    );
    expect(find.text('جارٍ التحميل…'), findsOneWidget);

    await pumpLocalized(
      tester,
      locale,
      ErrorDisplay(message: 'Server response', onRetry: () {}),
    );
    expect(find.text('Server response'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);

    await pumpLocalized(
      tester,
      locale,
      const EmptyState(icon: Icons.inbox_outlined, title: ''),
    );
    expect(find.text('لا توجد بيانات بعد'), findsOneWidget);

    await pumpLocalized(
      tester,
      locale,
      const PendingChangeBanner(
        modifications: {'Server field'},
        deletions: {'Server unit'},
      ),
    );
    expect(
      find.text('في انتظار المراجعة: تعديل Server field، حذف Server unit'),
      findsOneWidget,
    );
  });

  testWidgets('common shared states keep Chinese labels unchanged',
      (tester) async {
    const locale = Locale('zh', 'CN');
    await pumpLocalized(tester, locale, const LoadingIndicator());
    expect(find.text('加载中...'), findsOneWidget);

    await pumpLocalized(
      tester,
      locale,
      ErrorDisplay(message: 'Server response', onRetry: () {}),
    );
    expect(find.text('重试'), findsOneWidget);

    await pumpLocalized(
      tester,
      locale,
      const EmptyState(icon: Icons.inbox_outlined, title: ''),
    );
    expect(find.text('暂无数据'), findsOneWidget);

    await pumpLocalized(
      tester,
      locale,
      const PendingChangeBanner(
        modifications: {'Server field'},
        deletions: {'Server unit'},
      ),
    );
    expect(
      find.text('待管理员审核：修改Server field、删除Server unit'),
      findsOneWidget,
    );
  });

  testWidgets('selection widgets localize labels and preserve server values',
      (tester) async {
    final repository = _MockMerchantRepository();
    when(() => repository.listRegions(
          parentId: any(named: 'parentId'),
          level: any(named: 'level'),
        )).thenAnswer((_) async => [
          {'id': 10, 'name': 'Server Region'},
        ]);

    await pumpLocalized(
      tester,
      const Locale('en', 'US'),
      RegionSelectField(
        key: const ValueKey('en-region'),
        value: null,
        onChanged: (_) {},
        repository: repository,
      ),
    );
    expect(find.text('Country/region'), findsOneWidget);
    expect(find.text('Select'), findsNWidgets(4));
    await tester.tap(find.text('Select').first);
    await tester.pumpAndSettle();
    expect(find.text('Server Region'), findsOneWidget);
    await tester.tap(find.text('Server Region'));
    await tester.pumpAndSettle();

    await pumpLocalized(
      tester,
      const Locale('ar'),
      RegionSelectField(
        key: const ValueKey('ar-region'),
        value: null,
        onChanged: (_) {},
        repository: repository,
      ),
    );
    expect(find.text('البلد/المنطقة'), findsOneWidget);
    expect(find.text('اختر'), findsNWidgets(4));
    await tester.tap(find.text('اختر').first);
    await tester.pumpAndSettle();
    expect(find.text('Server Region'), findsOneWidget);
    await tester.tap(find.text('Server Region'));
    await tester.pumpAndSettle();

    await pumpLocalized(
      tester,
      const Locale('en', 'US'),
      const AliasTagsField(
        label: 'Aliases',
        initialTags: ['Server alias'],
        onTagsChanged: _ignoreTags,
      ),
    );
    expect(find.text('Press + to add'), findsOneWidget);
    final englishAdd = tester.widget<Tooltip>(find.byType(Tooltip).first);
    expect(englishAdd.message, 'Add');
    expect(find.text('Server alias'), findsOneWidget);

    await pumpLocalized(
      tester,
      const Locale('ar'),
      const AliasTagsField(
        label: 'Aliases',
        initialTags: ['Server alias'],
        onTagsChanged: _ignoreTags,
      ),
    );
    expect(find.text('اضغط + للإضافة'), findsOneWidget);
    final arabicAdd = tester.widget<Tooltip>(find.byType(Tooltip).first);
    expect(arabicAdd.message, 'إضافة');
    expect(find.text('Server alias'), findsOneWidget);

    await pumpLocalized(
      tester,
      const Locale('en', 'US'),
      const CalcContextMenuButton(),
    );
    final englishContext = tester.widget<Tooltip>(find.byType(Tooltip).first);
    expect(englishContext.message, 'Region / calculation scope / currency');

    await pumpLocalized(
      tester,
      const Locale('ar'),
      const CalcContextMenuButton(),
    );
    final arabicContext = tester.widget<Tooltip>(find.byType(Tooltip).first);
    expect(arabicContext.message, 'المنطقة / نطاق الحساب / العملة');

    await pumpLocalized(
      tester,
      const Locale('zh', 'CN'),
      RegionSelectField(
        key: const ValueKey('zh-region'),
        value: null,
        onChanged: (_) {},
        repository: repository,
      ),
    );
    expect(find.text('国家/地区'), findsOneWidget);
    expect(find.text('请选择'), findsNWidgets(4));
    await tester.tap(find.text('请选择').first);
    await tester.pumpAndSettle();
    expect(find.text('Server Region'), findsOneWidget);
    await tester.tap(find.text('Server Region'));
    await tester.pumpAndSettle();
  });

  testWidgets('calc context preserves server currency catalog values',
      (tester) async {
    installCurrencyCatalog(
      currencies: const [
        {
          'code': 'USD',
          'name': 'Server USD name',
          'display_name': 'Server USD display',
        },
        {'code': 'GBP', 'name': 'Server GBP name'},
        {'code': 'AUD'},
        {'code': 'CUSTOM'},
      ],
      regions: const [
        {'id': 10, 'name': 'Server Region'},
      ],
    );

    await pumpLocalized(
      tester,
      const Locale('en', 'US'),
      const CalcContextMenuButton(),
      size: const Size(900, 1600),
    );
    await tester.tap(find.byIcon(Icons.public));
    await tester.pumpAndSettle();
    final currencyDropdown = find.byType(DropdownButtonFormField<String>).last;
    await tester.ensureVisible(currencyDropdown);
    await tester.tap(currencyDropdown);
    await tester.pumpAndSettle();

    expect(find.text('Server USD display USD'), findsOneWidget);
    expect(find.text('Server GBP name GBP'), findsOneWidget);
    expect(find.text('AUD'), findsOneWidget);
    expect(find.text('CUSTOM'), findsOneWidget);
    expect(find.text('Chinese yuan AUD'), findsNothing);
    expect(find.text('Chinese yuan CUSTOM'), findsNothing);
  });

  testWidgets('nutrition and merchant widgets localize static display labels',
      (tester) async {
    const nutrition = NutritionInfo(
      entityId: 1,
      nutrients: [
        NutrientEntry(
          key: 'energy',
          label: 'Server nutrient',
          value: 120,
          unit: 'kcal',
        ),
      ],
    );

    await pumpLocalized(
      tester,
      const Locale('en', 'US'),
      NutritionCard(
        nutrition: nutrition,
        loading: false,
        saving: false,
        entityType: 'ingredient',
        entityId: 1,
        onSave: (_, __) async => null,
      ),
    );
    expect(find.text('Nutrition'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Server nutrient'), findsOneWidget);

    await pumpLocalized(
      tester,
      const Locale('ar'),
      NutritionCard(
        nutrition: nutrition,
        loading: false,
        saving: false,
        entityType: 'ingredient',
        entityId: 1,
        onSave: (_, __) async => null,
      ),
    );
    expect(find.text('القيم الغذائية'), findsOneWidget);
    expect(find.text('تعديل'), findsOneWidget);
    expect(find.text('Server nutrient'), findsOneWidget);

    const prices = [
      MerchantPrice(
        merchantId: 1,
        merchantName: 'Server Merchant',
        price: 6.88,
        unit: 'kg',
        isLowest: true,
      ),
    ];

    await pumpLocalized(
      tester,
      const Locale('en', 'US'),
      const MerchantPriceList(prices: prices, unit: 'kg'),
    );
    expect(find.text('Merchant prices'), findsOneWidget);
    expect(find.text('Lowest'), findsOneWidget);
    expect(find.text('Server Merchant'), findsOneWidget);

    await pumpLocalized(
      tester,
      const Locale('ar'),
      const MerchantPriceList(prices: prices, unit: 'kg'),
    );
    expect(find.text('أسعار المتاجر'), findsOneWidget);
    expect(find.text('الأقل'), findsOneWidget);
    expect(find.text('Server Merchant'), findsOneWidget);
  });

  testWidgets('merchant price list shows recorded date and greys out stale records',
      (tester) async {
    const prices = [
      MerchantPrice(
        merchantId: 1,
        merchantName: 'Fresh Merchant',
        price: 6.88,
        unit: 'kg',
        isLowest: true,
        recordedAt: '2026-09-01T00:00:00+00:00',
      ),
      MerchantPrice(
        merchantId: 2,
        merchantName: 'Stale Merchant',
        price: 1.0,
        unit: 'kg',
        recordedAt: '2025-01-01T00:00:00+00:00',
        isStale: true,
      ),
    ];

    await pumpLocalized(
      tester,
      const Locale('en', 'US'),
      const MerchantPriceList(prices: prices, unit: 'kg'),
    );
    expect(find.text('Fresh Merchant'), findsOneWidget);
    expect(find.text('Stale Merchant'), findsOneWidget);
    // 最低价徽标只出现在新鲜卡片上；陈旧卡片即使价格更低也不标
    expect(find.text('Lowest'), findsOneWidget);
    // 每张卡片显示记录日期（年份一定出现，日期格式随区域设置变化）
    expect(find.textContaining('2026'), findsOneWidget);
    expect(find.textContaining('2025'), findsOneWidget);
    // 陈旧卡片整体半透明置灰
    final staleText = find.text('Stale Merchant');
    final opacityFinder = find.ancestor(
      of: staleText,
      matching: find.byType(Opacity),
    );
    expect(opacityFinder, findsWidgets);
    final opacity = tester.widget<Opacity>(opacityFinder.first).opacity;
    expect(opacity, lessThan(1.0));
  });

  test('MerchantPrice.fromJson parses is_stale flag', () {
    final stale = MerchantPrice.fromJson({
      'merchant_id': 3,
      'merchant_name': 'X',
      'price': 2,
      'is_stale': true,
      'recorded_at': '2025-01-01T00:00:00+00:00',
    });
    expect(stale.isStale, isTrue);
    expect(MerchantPrice.fromJson(const {}).isStale, isFalse);
  });

  testWidgets('entity editors localize unit, nutrition, and price labels',
      (tester) async {
    await pumpLocalized(
      tester,
      const Locale('en', 'US'),
      EntityUnitsCard(
        entityType: 'ingredient',
        entityId: 1,
        units: const [
          EntityUnit(id: 1, unitName: 'Server unit', isDefault: true),
        ],
        unmappedUnits: const [],
        densities: const [],
        onAddUnit: (_) async => null,
        onEditUnit: (_, __) async => null,
        onDeleteUnit: (_) async => null,
        onAddDensity: (_) async => null,
        onDeleteDensity: (_) async => null,
      ),
    );
    expect(find.text('Units & densities'), findsOneWidget);
    expect(find.text('Server unit'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await pumpLocalized(
      tester,
      const Locale('ar'),
      EntityUnitsCard(
        entityType: 'ingredient',
        entityId: 1,
        units: const [
          EntityUnit(id: 1, unitName: 'Server unit', isDefault: true),
        ],
        unmappedUnits: const [],
        densities: const [],
        onAddUnit: (_) async => null,
        onEditUnit: (_, __) async => null,
        onDeleteUnit: (_) async => null,
        onAddDensity: (_) async => null,
        onDeleteDensity: (_) async => null,
      ),
    );
    expect(find.text('الوحدات والكثافات'), findsOneWidget);
    expect(find.text('Server unit'), findsOneWidget);
    await tester.ensureVisible(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('حذف'), findsOneWidget);
    expect(find.text('إلغاء'), findsOneWidget);

    await pumpLocalized(
      tester,
      const Locale('en', 'US'),
      NutritionEditScreen(scanRepository: const FakeNutritionLabelScanRepository(), 
        initialNutrients: const [],
        onSave: (_, __) async => null,
      ),
      size: const Size(900, 1200),
    );
    expect(find.text('Edit nutrition'), findsOneWidget);
    expect(find.text('Nutrient'), findsWidgets);
    expect(find.text('Save'), findsOneWidget);

    await pumpLocalized(
      tester,
      const Locale('ar'),
      NutritionEditScreen(scanRepository: const FakeNutritionLabelScanRepository(), 
        initialNutrients: const [],
        onSave: (_, __) async => null,
      ),
      size: const Size(900, 1200),
    );
    expect(find.text('تعديل القيم الغذائية'), findsOneWidget);
    expect(find.text('العنصر الغذائي'), findsWidgets);
    expect(find.text('حفظ'), findsOneWidget);

    await pumpLocalized(
      tester,
      const Locale('en', 'US'),
      PriceRecordEditScreen(
        arguments: const PriceRecordFormArguments(
          merchants: [],
          initialPrice: 6.88,
        ),
        priceRepository: _OfflinePriceRepository(),
        // 不联网：全局单位基准由注入的空列表回退到硬编码常量
        globalUnitNamesLoader: () async => const [],
      ),
      size: const Size(900, 1600),
    );
    expect(find.text('Edit price record'), findsOneWidget);
    expect(find.text('Price'), findsOneWidget);
    expect(find.text('Unit'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);

    await pumpLocalized(
      tester,
      const Locale('ar'),
      PriceRecordEditScreen(
        arguments: const PriceRecordFormArguments(
          merchants: [],
          initialPrice: 6.88,
        ),
        priceRepository: _OfflinePriceRepository(),
        // 不联网：全局单位基准由注入的空列表回退到硬编码常量
        globalUnitNamesLoader: () async => const [],
      ),
      size: const Size(900, 1600),
    );
    expect(find.text('تعديل سجل السعر'), findsOneWidget);
    expect(find.text('السعر'), findsOneWidget);
    expect(find.text('الوحدة'), findsOneWidget);
    expect(find.text('حفظ'), findsOneWidget);

    await pumpLocalized(
      tester,
      const Locale('zh', 'CN'),
      EntityUnitsCard(
        entityType: 'ingredient',
        entityId: 1,
        units: const [
          EntityUnit(id: 1, unitName: 'Server unit', isDefault: true),
        ],
        unmappedUnits: const [],
        densities: const [],
        onAddUnit: (_) async => null,
        onEditUnit: (_, __) async => null,
        onDeleteUnit: (_) async => null,
        onAddDensity: (_) async => null,
        onDeleteDensity: (_) async => null,
      ),
    );
    expect(find.text('单位与密度'), findsOneWidget);
    expect(find.text('Server unit'), findsOneWidget);
    expect(find.byTooltip('删除'), findsOneWidget);

    await pumpLocalized(
      tester,
      const Locale('zh', 'CN'),
      NutritionEditScreen(scanRepository: const FakeNutritionLabelScanRepository(), 
        initialNutrients: const [],
        onSave: (_, __) async => null,
      ),
      size: const Size(900, 1200),
    );
    expect(find.text('编辑营养成分'), findsOneWidget);
    expect(find.text('营养素'), findsWidgets);
    expect(find.text('保存'), findsOneWidget);

    await pumpLocalized(
      tester,
      const Locale('zh', 'CN'),
      PriceRecordEditScreen(
        arguments: const PriceRecordFormArguments(
          merchants: [],
          initialPrice: 6.88,
        ),
        priceRepository: _OfflinePriceRepository(),
        // 不联网：全局单位基准由注入的空列表回退到硬编码常量
        globalUnitNamesLoader: () async => const [],
      ),
      size: const Size(900, 1600),
    );
    expect(find.text('编辑价格记录'), findsOneWidget);
    expect(find.text('价格'), findsOneWidget);
    expect(find.text('单位'), findsOneWidget);
    expect(find.text('保存'), findsOneWidget);
  });

  testWidgets('price editor preserves server currency catalog values',
      (tester) async {
    installCurrencyCatalog(
      currencies: const [
        {
          'code': 'USD',
          'name': 'Server USD name',
          'display_name': 'Server USD display',
        },
        {'code': 'GBP', 'name': 'Server GBP name'},
        {'code': 'AUD'},
        {'code': 'CUSTOM'},
      ],
    );

    await pumpLocalized(
      tester,
      const Locale('en', 'US'),
      const PriceRecordEditScreen(
        arguments: PriceRecordFormArguments(
          merchants: [],
          initialPrice: 6.88,
          initialCurrency: 'AUD',
        ),
      ),
      size: const Size(900, 1600),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_drop_down).first);
    await tester.pumpAndSettle();

    expect(find.text('Server USD display USD'), findsOneWidget);
    expect(find.text('Server GBP name GBP'), findsOneWidget);
    expect(find.text('AUD'), findsWidgets);
    expect(find.text('CUSTOM'), findsOneWidget);
    expect(find.text('null AUD'), findsNothing);
    expect(find.text('null CUSTOM'), findsNothing);
  });
}

void _ignoreTags(List<String> tags) {}
