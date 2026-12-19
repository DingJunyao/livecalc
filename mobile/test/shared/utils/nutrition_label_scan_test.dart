import 'package:flutter_test/flutter_test.dart';
import 'package:com_a4ding_livecalc/features/nutrition/models/nutrition_label_scan.dart';
import 'package:com_a4ding_livecalc/shared/utils/nutrition_basis.dart';
import 'package:com_a4ding_livecalc/shared/utils/nutrition_label_scan.dart';

void main() {
  group('normalizeScanUnit', () {
    test('服务端希腊 μ 统一成移动端微符号 µ；空值回落 g', () {
      expect(normalizeScanUnit('μg'), 'µg');
      expect(normalizeScanUnit('µg'), 'µg');
      expect(normalizeScanUnit('mg'), 'mg');
      expect(normalizeScanUnit(' kJ '), 'kJ');
      expect(normalizeScanUnit(''), 'g');
    });
  });

  group('coerceScannedUnit', () {
    test('本来就在候选里：原样保留', () {
      expect(
        coerceScannedUnit(1822, 'kJ', const ['kcal', 'kJ']),
        const ScannedUnitFit(1822, 'kJ', true),
      );
    });

    test('质量单位按系数折算，去掉浮点噪声', () {
      expect(
        coerceScannedUnit(1200, 'mg', const ['g']),
        const ScannedUnitFit(1.2, 'g', true),
      );
      expect(
        coerceScannedUnit(60, 'μg', const ['mg', 'g']),
        const ScannedUnitFit(0.06, 'mg', true),
      );
      expect(
        coerceScannedUnit(2.5, 'kg', const ['g']),
        const ScannedUnitFit(2500, 'g', true),
      );
      // 服务端 μ → 移动端 µ 后再比对
      expect(
        coerceScannedUnit(120, 'μg', const ['mg']),
        const ScannedUnitFit(0.12, 'mg', true),
      );
    });

    test('能量只在标签单位不可选时换算（1 kcal = 4.184 kJ）', () {
      final fit = coerceScannedUnit(435, 'kcal', const ['kJ']);
      expect(fit.allowed, isTrue);
      expect(fit.unit, 'kJ');
      expect(fit.value, closeTo(1820.04, 1e-6));
    });

    test('折不到候选单位：原样返回并标 allowed=false（由调用方补候选）', () {
      expect(
        coerceScannedUnit(300, 'IU', const ['mg', 'g']),
        const ScannedUnitFit(300, 'IU', false),
      );
      // 体积与质量不互通
      expect(
        coerceScannedUnit(250, 'mL', const ['g', 'mg']),
        const ScannedUnitFit(250, 'mL', false),
      );
    });
  });

  group('模型解析', () {
    test('NutritionLabelScanStatus：可用 / 额度用完 / 未开放', () {
      final ok = NutritionLabelScanStatus.fromJson({
        'available': true,
        'reason': null,
        'method': 'system_ai',
        'provider': 'openai',
        'remaining': 3,
      });
      expect(ok.available, isTrue);
      expect(ok.limitReached, isFalse);
      expect(ok.remaining, 3);
      expect(ok.provider, 'openai');

      final limited = NutritionLabelScanStatus.fromJson({
        'available': false,
        'reason': 'limit_reached',
        'method': 'system_ai',
        'remaining': 0,
      });
      expect(limited.available, isFalse);
      expect(limited.limitReached, isTrue);

      final disabled = NutritionLabelScanStatus.fromJson({
        'available': false,
        'reason': 'scope_disabled',
        'method': 'rule',
      });
      expect(disabled.available, isFalse);
      expect(disabled.limitReached, isFalse);
      expect(disabled.remaining, isNull);
    });

    test('NutritionLabelScanResult：营养素 / 基准 / 名称 / 警告', () {
      final result = NutritionLabelScanResult.fromJson({
        'nutrients': [
          {'key': 'energy', 'name': '能量', 'value': 1822, 'unit': 'kJ', 'raw_name': '能量'},
          {'key': null, 'name': '牛磺酸', 'value': 50, 'unit': 'mg', 'raw_name': '牛磺酸'},
        ],
        'basis': {'amount': 30, 'unit': 'g'},
        'product_name': ' XX牌 味精 ',
        'warnings': [
          {'code': 'bound', 'name': '饱和脂肪', 'bound': '≤', 'value': 0.3},
          {'code': 'unit_unknown', 'name': '钙', 'unit': 'XX'},
          {'code': 'basis_fallback'},
          {'code': 'some_future_code'},
        ],
        'method': 'system_ai',
        'provider': 'openai',
      });
      expect(result.nutrients.map((n) => n.name), ['能量', '牛磺酸']);
      expect(result.nutrients.first.key, 'energy');
      expect(result.nutrients.last.key, isNull);
      expect(result.nutrients.last.value, 50);
      expect(result.basis.amount, 30);
      expect(result.basis.unit, 'g');
      expect(result.productName, 'XX牌 味精');
      expect(result.warnings.map((w) => w.code), [
        ScanWarningCode.bound,
        ScanWarningCode.unitUnknown,
        ScanWarningCode.basisFallback,
        ScanWarningCode.basisFallback, // 未知码按基准回退处理（不抛错）
      ]);
      expect(result.warnings.first.bound, '≤');
      expect(result.warnings.first.value, 0.3);
      expect(result.method, 'system_ai');
      expect(result.provider, 'openai');
    });

    test('NutritionLabelScanResult：缺省基准回落每 100 g，空名称归一为 null', () {
      final result = NutritionLabelScanResult.fromJson({
        'nutrients': [],
        'product_name': '  ',
      });
      expect(result.basis.amount, kDefaultNutritionBasisAmount);
      expect(result.basis.unit, kDefaultNutritionBasisUnit);
      expect(result.productName, isNull);
      expect(result.warnings, isEmpty);
    });
  });
}
