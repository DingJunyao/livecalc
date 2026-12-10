import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:com_a4ding_livecalc/core/api/api_client.dart';
import 'package:com_a4ding_livecalc/features/auth/models/user.dart';
import 'package:com_a4ding_livecalc/features/auth/providers/auth_provider.dart';
import 'package:com_a4ding_livecalc/features/auth/repositories/auth_repository.dart';
import 'package:com_a4ding_livecalc/features/profile/screens/profile_screen.dart';
import 'package:com_a4ding_livecalc/core/layout/vertical_bar_edge.dart';
import 'package:com_a4ding_livecalc/l10n/app_localizations.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

/// 测试环境下真实 HTTP 会挂起：让 /currencies 请求立即失败，
/// 使默认币种对话框走本地兜底币种列表（覆盖列表文案展示）。
class _OfflineAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
      message: 'offline in test',
    );
  }

  @override
  void close({bool force = false}) {}
}

/// 测试用：`/currencies` 返回后端按 Accept-Language 本地化后的 display_name，
/// name 保持数据库里的中文原值（旧实现直接展示了它）。
class _CurrenciesAdapter implements HttpClientAdapter {
  _CurrenciesAdapter(this.displayNames);

  final Map<String, String> displayNames;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final payload = [
      for (final entry in displayNames.entries)
        {
          'code': entry.key,
          'name': entry.key == 'CNY' ? '人民币' : '美元',
          'display_name': entry.value,
          'symbol': '¤',
          'decimals': 2,
        },
    ];
    return ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// 测试用：`/calc-scopes` 返回一个自定义范围（验证默认范围对话框的自定义选项）。
class _CalcScopesAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final payload = [
      {
        'id': 5,
        'name': '老家周边',
        'region_ids': [12, 34],
        'regions': [
          {'id': 12, 'name': '灵宝市', 'display_name': '灵宝市', 'level': 3},
          {'id': 34, 'name': '三门峡市', 'display_name': '三门峡市', 'level': 2},
        ],
        'is_default': false,
      },
    ];
    return ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late AuthNotifier notifier;

  setUp(() {
    ApiClient.instance.updateBaseUrl('https://example.test');
    notifier = AuthNotifier(MockAuthRepository());
  });

  Future<void> pumpScreen(
    WidgetTester tester,
    User user, {
    Locale locale = const Locale('zh', 'CN'),
  }) async {
    notifier.state = AuthState(status: AuthStatus.authenticated, user: user);
    await tester.pumpWidget(ProviderScope(
      overrides: [authProvider.overrideWith((ref) => notifier)],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ProfileScreen(),
      ),
    ));
  }

  testWidgets('显示昵称（nickname 优先）与邮箱', (tester) async {
    await pumpScreen(
      tester,
      const User(
        id: 1,
        username: 'alice',
        email: 'a@test.com',
        nickname: '小艾',
      ),
    );

    expect(find.text('小艾'), findsOneWidget);
    expect(find.text('a@test.com'), findsOneWidget);
    expect(find.text('alice'), findsNothing);
  });

  testWidgets('English profile shows localized settings labels',
      (tester) async {
    await pumpScreen(
      tester,
      const User(id: 1, username: 'alice', email: 'a@test.com'),
      locale: const Locale('en', 'US'),
    );

    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Regional format'), findsOneWidget);
  });

  testWidgets('无昵称时显示用户名', (tester) async {
    await pumpScreen(
      tester,
      const User(id: 2, username: 'bob', email: 'b@test.com'),
    );

    expect(find.text('bob'), findsOneWidget);
  });

  testWidgets('有头像时 CircleAvatar 使用网络图，卡片可点（chevron）', (tester) async {
    await pumpScreen(
      tester,
      const User(
        id: 1,
        username: 'alice',
        email: 'a@test.com',
        avatar: 'avatars/x.png',
      ),
    );

    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar).first);
    expect(avatar.foregroundImage, isA<NetworkImage>());
    expect(
      find.descendant(
        of: find.byType(Card).first,
        matching: find.byIcon(Icons.chevron_right),
      ),
      findsOneWidget,
    );
  });

  testWidgets('无头像时 CircleAvatar 显示首字母', (tester) async {
    await pumpScreen(
      tester,
      const User(id: 3, username: 'carol', email: 'c@test.com'),
    );

    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar).first);
    expect(avatar.foregroundImage, isNull);
    expect(find.text('c'), findsOneWidget);
  });

  testWidgets('设置区无预算设置，单位偏好/营养目标可点', (tester) async {
    notifier.state = const AuthState(
      status: AuthStatus.authenticated,
      user: User(id: 1, username: 'alice', email: 'a@test.com'),
    );
    final router = GoRouter(
      initialLocation: '/profile',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (_, __) => const ProfileScreen(),
        ),
        GoRoute(
          path: '/profile/settings/unit-preferences',
          builder: (_, __) => const Scaffold(body: Text('单位偏好页')),
        ),
        GoRoute(
          path: '/profile/settings/nutrition-goals',
          builder: (_, __) => const Scaffold(body: Text('营养目标页')),
        ),
      ],
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [authProvider.overrideWith((ref) => notifier)],
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('预算设置'), findsNothing);
    expect(find.text('单位偏好'), findsOneWidget);
    expect(find.text('营养目标'), findsOneWidget);

    // 设置项增多后目标行可能在折叠区外，先滚动到可见再点
    await tester.ensureVisible(find.text('单位偏好'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('单位偏好'));
    await tester.pumpAndSettle();
    expect(find.text('单位偏好页'), findsOneWidget);
  });

  testWidgets('启动时起始页：默认推荐，选计价后更新并持久化', (tester) async {
    SharedPreferences.setMockInitialValues({});
    notifier.state = const AuthState(
      status: AuthStatus.authenticated,
      user: User(id: 1, username: 'alice', email: 'a@test.com'),
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [authProvider.overrideWith((ref) => notifier)],
      child: const MaterialApp(
        locale: Locale('zh', 'CN'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProfileScreen(),
      ),
    ));
    await tester.pumpAndSettle();

    // 设置区出现「启动时起始页」，trailing 显示当前值「推荐」
    expect(find.text('启动时起始页'), findsOneWidget);
    expect(find.text('推荐'), findsOneWidget);

    // 打开对话框，三个选项都在
    await tester.tap(find.text('启动时起始页'));
    await tester.pumpAndSettle();
    expect(find.text('计价'), findsOneWidget);
    expect(find.text('菜谱'), findsOneWidget);

    // 选「计价」→ 对话框关闭 → trailing 更新
    await tester.tap(find.text('计价'));
    await tester.pumpAndSettle();
    expect(find.text('启动时起始页'), findsOneWidget);
    expect(find.text('推荐'), findsNothing);
    expect(find.text('计价'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('startup_page'), 'prices');
  });

  testWidgets('默认计算范围对话框：省份/城市/区县表述统一 + 自定义范围选项', (tester) async {
    notifier.state = const AuthState(
      status: AuthStatus.authenticated,
      user: User(id: 1, username: 'alice', email: 'a@test.com'),
    );
    // 让 /calc-scopes 返回一个自定义范围（对话框应追加为附加选项）
    // AuthInterceptor 依赖 secure storage 平台通道，测试里 mock 掉才不会挂起
    const storageChannel =
        MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (call) async => null);
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, null));
    final dio = ApiClient.instance.dio;
    final originalAdapter = dio.httpClientAdapter;
    dio.httpClientAdapter = _CalcScopesAdapter();
    addTearDown(() => dio.httpClientAdapter = originalAdapter);
    await tester.pumpWidget(ProviderScope(
      overrides: [authProvider.overrideWith((ref) => notifier)],
      child: const MaterialApp(
        locale: Locale('zh', 'CN'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProfileScreen(),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('默认计算范围'));
    await tester.pumpAndSettle();

    // 与商家维护页「国家/地区、省份、城市、区县」表述一致，不再用省级/地级/县级
    expect(find.text('省份'), findsOneWidget);
    expect(find.text('城市'), findsOneWidget);
    expect(find.text('区县'), findsOneWidget);
    expect(find.text('省级'), findsNothing);
    expect(find.text('地级'), findsNothing);
    expect(find.text('县级'), findsNothing);
    // 自定义范围作为附加选项出现（value = custom:<id>，名称 + 地区摘要）
    expect(find.text('老家周边'), findsOneWidget);
    expect(find.text('灵宝市、三门峡市'), findsOneWidget);
  });

  testWidgets('默认币种对话框：列表显示「名称 代码」', (tester) async {
    notifier.state = const AuthState(
      status: AuthStatus.authenticated,
      user: User(id: 1, username: 'alice', email: 'a@test.com'),
    );
    // AuthInterceptor 会在测试环境挂起于 secure storage 平台通道：
    // mock 通道返回 null，让请求继续走到 offline adapter 并快速失败。
    const storageChannel =
        MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (call) async => null);
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, null));
    // 让 /currencies 请求立即失败，走兜底列表
    final dio = ApiClient.instance.dio;
    final originalAdapter = dio.httpClientAdapter;
    dio.httpClientAdapter = _OfflineAdapter();
    addTearDown(() => dio.httpClientAdapter = originalAdapter);
    await tester.pumpWidget(ProviderScope(
      overrides: [authProvider.overrideWith((ref) => notifier)],
      child: const MaterialApp(
        locale: Locale('zh', 'CN'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProfileScreen(),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('默认币种'));
    await tester.pumpAndSettle();

    // 列表项为「全称 三字母」，不再是「符号 全称」
    expect(find.text('人民币 CNY'), findsOneWidget);
    expect(find.text('美元 USD'), findsOneWidget);
    expect(find.textContaining('¥ 人民币'), findsNothing);
  });

  testWidgets('默认币种对话框优先使用接口本地化的 display_name', (tester) async {
    const storageChannel =
        MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (call) async => null);
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, null));

    final dio = ApiClient.instance.dio;
    final originalAdapter = dio.httpClientAdapter;
    dio.httpClientAdapter = _CurrenciesAdapter(const {
      'CNY': 'Chinese yuan',
      'USD': 'US dollar',
    });
    addTearDown(() => dio.httpClientAdapter = originalAdapter);

    await pumpScreen(
      tester,
      const User(id: 1, username: 'alice', email: 'a@test.com'),
      locale: const Locale('en', 'US'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Default currency'));
    await tester.pumpAndSettle();

    // 接口 display_name 已按 Accept-Language 本地化，应优先于数据库中文 name。
    expect(find.text('Chinese yuan CNY'), findsOneWidget);
    expect(find.text('US dollar USD'), findsOneWidget);
    expect(find.text('人民币 CNY'), findsNothing);
    expect(find.text('美元 USD'), findsNothing);
  });

  testWidgets('English fallback currency names are localized', (tester) async {
    const expectedNames = {
      'CNY': 'Chinese yuan',
      'USD': 'US dollar',
      'EUR': 'Euro',
      'GBP': 'British pound',
      'JPY': 'Japanese yen',
      'HKD': 'Hong Kong dollar',
      'KRW': 'South Korean won',
      'SGD': 'Singapore dollar',
      'AUD': 'Australian dollar',
      'CAD': 'Canadian dollar',
      'TWD': 'New Taiwan dollar',
      'THB': 'Thai baht',
      'MYR': 'Malaysian ringgit',
      'VND': 'Vietnamese dong',
      'RUB': 'Russian ruble',
      'AED': 'UAE dirham',
      'BGN': 'Bulgarian lev',
      'BRL': 'Brazilian real',
      'CHF': 'Swiss franc',
      'CZK': 'Czech koruna',
      'DKK': 'Danish krone',
      'HUF': 'Hungarian forint',
      'IDR': 'Indonesian rupiah',
      'ILS': 'Israeli new shekel',
      'INR': 'Indian rupee',
      'ISK': 'Icelandic króna',
      'MXN': 'Mexican peso',
      'NOK': 'Norwegian krone',
      'NZD': 'New Zealand dollar',
      'PHP': 'Philippine peso',
      'PLN': 'Polish złoty',
      'RON': 'Romanian leu',
      'SEK': 'Swedish krona',
      'TRY': 'Turkish lira',
      'ZAR': 'South African rand',
    };

    notifier.state = const AuthState(
      status: AuthStatus.authenticated,
      user: User(id: 1, username: 'alice', email: 'a@test.com'),
    );
    const storageChannel =
        MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (call) async => null);
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, null));
    final dio = ApiClient.instance.dio;
    final originalAdapter = dio.httpClientAdapter;
    dio.httpClientAdapter = _OfflineAdapter();
    addTearDown(() => dio.httpClientAdapter = originalAdapter);

    await pumpScreen(
      tester,
      const User(id: 1, username: 'alice', email: 'a@test.com'),
      locale: const Locale('en', 'US'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Default currency'));
    await tester.pumpAndSettle();

    expectedNames.forEach((code, name) {
      expect(find.text('$name $code'), findsOneWidget);
    });
  });

  testWidgets('Arabic fallback currency names are localized', (tester) async {
    const expectedNames = {
      'CNY': 'اليوان الصيني',
      'USD': 'الدولار الأمريكي',
      'EUR': 'اليورو',
      'GBP': 'الجنيه الإسترليني',
      'JPY': 'الين الياباني',
      'HKD': 'الدولار الهونغ كونغي',
      'KRW': 'الوون الكوري الجنوبي',
      'SGD': 'الدولار السنغافوري',
      'AUD': 'الدولار الأسترالي',
      'CAD': 'الدولار الكندي',
      'TWD': 'الدولار التايواني الجديد',
      'THB': 'البات التايلاندي',
      'MYR': 'الرينغيت الماليزي',
      'VND': 'الدونغ الفيتنامي',
      'RUB': 'الروبل الروسي',
      'AED': 'الدرهم الإماراتي',
      'BGN': 'الليف البلغاري',
      'BRL': 'الريال البرازيلي',
      'CHF': 'الفرنك السويسري',
      'CZK': 'الكورونا التشيكية',
      'DKK': 'الكرون الدنماركي',
      'HUF': 'الفورنت المجري',
      'IDR': 'الروبية الإندونيسية',
      'ILS': 'الشيكل الإسرائيلي الجديد',
      'INR': 'الروبية الهندية',
      'ISK': 'الكرونة الآيسلندية',
      'MXN': 'البيزو المكسيكي',
      'NOK': 'الكرونة النرويجية',
      'NZD': 'الدولار النيوزيلندي',
      'PHP': 'البيزو الفلبيني',
      'PLN': 'الزلوتي البولندي',
      'RON': 'الليو الروماني',
      'SEK': 'الكرونا السويدية',
      'TRY': 'الليرة التركية',
      'ZAR': 'الراند الجنوب أفريقي',
    };

    notifier.state = const AuthState(
      status: AuthStatus.authenticated,
      user: User(id: 1, username: 'alice', email: 'a@test.com'),
    );
    const storageChannel =
        MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (call) async => null);
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, null));
    final dio = ApiClient.instance.dio;
    final originalAdapter = dio.httpClientAdapter;
    dio.httpClientAdapter = _OfflineAdapter();
    addTearDown(() => dio.httpClientAdapter = originalAdapter);

    await pumpScreen(
      tester,
      const User(id: 1, username: 'alice', email: 'a@test.com'),
      locale: const Locale('ar'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('العملة الافتراضية'));
    await tester.pumpAndSettle();

    expectedNames.forEach((code, name) {
      expect(find.text('$name $code'), findsOneWidget);
    });
  });

  // 保存按钮位置对话框：Duo 上多一句「有侧边栏时总在侧边栏上部分」。
  // 是否 Duo = 折叠屏比例（isFoldableScreenShape）+ Duo 信号，与壳层 _isDuo 同口径：
  // mediaQuery 尺寸也要给对——普通 iPhone 真机可能上报角状遮挡区（能过簇过滤），
  // 靠比例闸门挡住，否则非 Duo 设备也会看到提示。
  Future<void> pumpProfileWithDialog(
    WidgetTester tester, {
    required DuoLayoutInfo layout,
    required Size size,
  }) async {
    tester.view.physicalSize = Size(size.width * 3, size.height * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    notifier.state = const AuthState(
      status: AuthStatus.authenticated,
      user: User(id: 1, username: 'alice', email: 'a@test.com'),
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [authProvider.overrideWith((ref) => notifier)],
      child: DuoLayoutScope(
        layout: layout,
        railWidth: 0,
        child: const MaterialApp(
          locale: Locale('zh', 'CN'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProfileScreen(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final row = find.text('保存按钮位置');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
  }

  const duoRailNote = '如果显示了侧边栏，则无论选哪项，保存按钮都固定在侧边栏上部分。';

  testWidgets('保存按钮位置（Duo）：提示有侧边栏时总在侧边栏上部分', (tester) async {
    // 内屏展开竖屏 669×951（比例 0.70）+ 展开竖屏实测右上状态簇 144×82。
    await pumpProfileWithDialog(
      tester,
      size: const Size(669, 951),
      layout: const DuoLayoutInfo(
        width: 669,
        height: 951,
        occlusions: [Rect.fromLTRB(525, 0, 669, 82)],
      ),
    );
    expect(find.text(duoRailNote), findsOneWidget);
  });

  testWidgets('保存按钮位置（非 Duo 整条状态栏）：不显示该提示', (tester) async {
    // iPhone 18 Pro 模拟器形态：整条状态栏 402×54 上报为遮挡区（会被簇过滤掉）。
    await pumpProfileWithDialog(
      tester,
      size: const Size(402, 874),
      layout: const DuoLayoutInfo(
        width: 402,
        height: 874,
        occlusions: [Rect.fromLTRB(0, 0, 402, 54)],
      ),
    );
    expect(find.text(duoRailNote), findsNothing);
  });

  testWidgets('保存按钮位置（非 Duo 真机角状遮挡区）：不显示该提示', (tester) async {
    // 普通 iPhone 真机可能上报角状遮挡区（右上 144×82 能过簇过滤），
    // 但屏幕比例 402/874≈0.46 不像折叠屏 → 比例闸门必须把它挡住。
    await pumpProfileWithDialog(
      tester,
      size: const Size(402, 874),
      layout: const DuoLayoutInfo(
        width: 402,
        height: 874,
        occlusions: [Rect.fromLTRB(258, 0, 402, 82)],
      ),
    );
    expect(find.text(duoRailNote), findsNothing);
  });
}
