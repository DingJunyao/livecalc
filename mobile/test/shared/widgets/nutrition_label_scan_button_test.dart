import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:com_a4ding_livecalc/features/nutrition/models/nutrition_label_scan.dart';
import 'package:com_a4ding_livecalc/features/nutrition/repositories/nutrition_label_scan_repository.dart';
import 'package:com_a4ding_livecalc/features/nutrition/widgets/nutrition_label_scan_button.dart';
import 'package:com_a4ding_livecalc/shared/screens/nutrition_edit_screen.dart';
import 'package:com_a4ding_livecalc/shared/utils/nutrition_basis.dart';
import 'package:com_a4ding_livecalc/l10n/app_localizations.dart';

class _FakeScanRepo implements NutritionLabelScanRepository {
  NutritionLabelScanStatus statusValue;
  NutritionLabelScanResult? scanResult;
  Object? scanError;
  int scanCalls = 0;
  Uint8List? lastBytes;

  _FakeScanRepo(this.statusValue);

  @override
  Future<NutritionLabelScanStatus> status() async => statusValue;

  @override
  Future<NutritionLabelScanResult> scan(Uint8List bytes) async {
    scanCalls += 1;
    lastBytes = bytes;
    final error = scanError;
    if (error != null) throw error;
    return scanResult!;
  }
}

const _availableStatus = NutritionLabelScanStatus(
  available: true,
  method: 'system_ai',
  provider: 'openai',
  remaining: 3,
);

const _scanResult = NutritionLabelScanResult(
  nutrients: [
    ScannedNutrient(
      key: 'energy',
      name: '能量',
      value: 1822,
      unit: 'kJ',
      rawName: '能量',
    ),
    ScannedNutrient(
      key: 'protein',
      name: '蛋白质',
      value: 8,
      unit: 'g',
      rawName: '蛋白质',
    ),
    ScannedNutrient(
      key: null,
      name: '牛磺酸',
      value: 50,
      unit: 'mg',
      rawName: '牛磺酸',
    ),
  ],
  basis: NutritionBasis(amount: 30, unit: 'g'),
  productName: 'XX牌 味精',
  warnings: [
    ScanWarning(
      code: ScanWarningCode.bound,
      name: '蛋白质',
      bound: '≤',
      value: 8,
    ),
  ],
  method: 'system_ai',
  provider: 'openai',
);

Widget _app({
  required _FakeScanRepo repo,
  ValueChanged<NutritionLabelScanResult>? onScanned,
  ScanImageLoader? imageLoader,
}) {
  return ProviderScope(
    child: MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: NutritionEditScreen(
        basisUnitsLoader: () async => const [],
        scanRepository: repo,
        scanImageLoader: imageLoader,
        onScanned: onScanned,
        onSave: (rows, basis) async => null,
      ),
    ),
  );
}

/// 编辑器有默认七行 + 按钮区，给足屏幕高度避免点击落空。
void _useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {

  testWidgets('可用时显示入口与剩余次数；拍照识别后替换行与基准', (tester) async {
    _useTallScreen(tester);
    final repo = _FakeScanRepo(_availableStatus)
      ..scanResult = _scanResult;
    NutritionLabelScanResult? scanned;
    var pickedSource = '';
    final fakeBytes = Uint8List.fromList([0xff, 0xd8, 0xff, 0x00]);

    await tester.pumpWidget(_app(
      repo: repo,
      onScanned: (result) => scanned = result,
      imageLoader: (context, source) async {
        pickedSource = source.toString();
        return fakeBytes;
      },
    ));
    await tester.pumpAndSettle();

    expect(find.text('拍照识别'), findsOneWidget);
    expect(find.text('今日剩余 3 次'), findsOneWidget);

    await tester.tap(find.text('拍照识别'));
    await tester.pumpAndSettle();
    // 底部弹层：拍照 / 选择照片 + 隐私说明
    expect(find.text('拍照'), findsOneWidget);
    expect(find.text('选择照片'), findsOneWidget);
    expect(find.text('照片会发送给 AI 服务，只用于本次识别'), findsOneWidget);

    await tester.tap(find.text('拍照'));
    await tester.pumpAndSettle();

    expect(pickedSource, contains('camera'));
    expect(repo.scanCalls, 1);
    expect(repo.lastBytes, fakeBytes);
    expect(scanned, same(repo.scanResult));

    // 行被替换成识别结果：数值、标签、自定义项都在；默认七行里未识别的项目已消失
    expect(find.text('1822'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('50'), findsOneWidget);
    expect(find.text('牛磺酸'), findsOneWidget);
    expect(find.text('钠'), findsNothing);
    // 基准换成标签上的「每 30 g」
    expect(find.widgetWithText(TextField, '30'), findsOneWidget);
    // 提示语合并成一条 SnackBar（含警告）
    expect(find.textContaining('已识别 3 项营养成分'), findsOneWidget);
  });

  testWidgets('额度用完：入口保留但禁用并提示', (tester) async {
    _useTallScreen(tester);
    final repo = _FakeScanRepo(const NutritionLabelScanStatus(
      available: false,
      reason: 'limit_reached',
      method: 'system_ai',
      remaining: 0,
    ));
    await tester.pumpWidget(_app(repo: repo));
    await tester.pumpAndSettle();

    expect(find.text('拍照识别'), findsOneWidget);
    expect(find.text('今天的 AI 使用次数已用完'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.ancestor(
      of: find.text('拍照识别'),
      matching: find.byWidgetPredicate((w) => w is FilledButton),
    ));
    expect(button.onPressed, isNull);
  });

  testWidgets('管理员未开放 / AI 未配置：入口不渲染', (tester) async {
    _useTallScreen(tester);
    for (final reason in const ['scope_disabled', 'not_configured', 'method_rule']) {
      final repo = _FakeScanRepo(NutritionLabelScanStatus(
        available: false,
        reason: reason,
        method: 'rule',
      ));
      await tester.pumpWidget(_app(repo: repo));
      await tester.pumpAndSettle();
      expect(find.text('拍照识别'), findsNothing, reason: reason);
    }
  });

  testWidgets('识别失败：提示后端 detail，原行保持不变', (tester) async {
    _useTallScreen(tester);
    final repo = _FakeScanRepo(_availableStatus);
    // 与服务端 4xx/5xx 同形的失败（detail 由客户端原样展示）
    final options = RequestOptions(path: '/nutrition/scan-label');
    repo.scanError = DioException(
      requestOptions: options,
      response: Response(
        requestOptions: options,
        statusCode: 422,
        data: {'detail': '图片里没有找到营养成分表，请对准包装上的营养成分表重拍'},
      ),
    );

    await tester.pumpWidget(_app(
      repo: repo,
      imageLoader: (context, source) async => Uint8List.fromList([1, 2, 3]),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('拍照识别'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('选择照片'));
    await tester.pumpAndSettle();

    expect(find.text('图片里没有找到营养成分表，请对准包装上的营养成分表重拍'), findsOneWidget);
    // 原始默认行还在
    expect(find.text('钠'), findsOneWidget);
  });

  testWidgets('网络异常无 detail：走通用失败文案', (tester) async {
    _useTallScreen(tester);
    final repo = _FakeScanRepo(_availableStatus);
    repo.scanError = DioException(
      requestOptions: RequestOptions(path: '/nutrition/scan-label'),
    );
    await tester.pumpWidget(_app(
      repo: repo,
      imageLoader: (context, source) async => Uint8List.fromList([1, 2, 3]),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('拍照识别'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('拍照'));
    await tester.pumpAndSettle();

    expect(find.text('识别失败，请稍后重试'), findsOneWidget);
  });
}
