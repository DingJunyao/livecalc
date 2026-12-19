import 'package:flutter_test/flutter_test.dart';
import 'package:com_a4ding_livecalc/shared/utils/spec_parser.dart';
import 'package:com_a4ding_livecalc/shared/utils/price_prefill.dart';

void main() {
  group('parseSpecs', () {
    test('提取质量/体积/计数规格', () {
      expect(parseSpecs('有机菠菜 300g'), [const ParsedSpec(300, 'g')]);
      expect(parseSpecs('纯牛奶 250ML'), [const ParsedSpec(250, 'mL')]);
      expect(parseSpecs('洗衣液 2L'), [const ParsedSpec(2, 'L')]);
      expect(parseSpecs('五花肉 1.5斤'), [const ParsedSpec(1.5, '斤')]);
      expect(parseSpecs('抽纸 3包'), [const ParsedSpec(3, '包')]);
      expect(parseSpecs('菠菜 300克'), [const ParsedSpec(300, 'g')]);
    });

    test('primarySpec 取最后一个匹配', () {
      expect(primarySpec('鸡蛋 10枚 500g'), const ParsedSpec(500, 'g'));
      expect(primarySpec('无规格商品'), isNull);
    });

    test('忽略非食品规格单位与空值', () {
      expect(parseSpecs('维生素 500mg'), isEmpty);
      expect(parseSpecs(''), isEmpty);
      expect(parseSpecs(null), isEmpty);
    });

    test('stripSpec / lastSpecSuffix：变体命名基底与规格后缀', () {
      expect(stripSpec('菠菜 300g'), '菠菜');
      expect(stripSpec('无规格商品'), '无规格商品');
      expect(stripSpec(null), '');
      expect(lastSpecSuffix('菠菜 300g'), '300g');
      expect(lastSpecSuffix('鸡蛋 10枚 500g'), '500g');
      expect(lastSpecSuffix('无规格商品'), '');
    });
  });

  group('defaultRecordQuantity', () {
    UnitInfoIndex index() => {
          '斤': const UnitTypeInfo(unitType: 'mass', siFactor: 0.5),
          'g': const UnitTypeInfo(unitType: 'mass', siFactor: 0.001),
          'kg': const UnitTypeInfo(unitType: 'mass', siFactor: 1),
          'mL': const UnitTypeInfo(unitType: 'volume', siFactor: 0.001),
          'L': const UnitTypeInfo(unitType: 'volume', siFactor: 1),
          '袋': const UnitTypeInfo(unitType: 'count', siFactor: null),
        };

    test('规格优先：同名直取、异名按类型折算', () {
      final idx = index();
      expect(
        defaultRecordQuantity(
          spec: const (300, 'g'),
          currentUnit: 'g',
          prefUnitName: '斤',
          unitIndex: idx,
        ),
        300,
      );
      expect(
        defaultRecordQuantity(
          spec: const (300, 'g'),
          currentUnit: '斤',
          prefUnitName: '斤',
          unitIndex: idx,
        ),
        0.6,
      );
      expect(
        defaultRecordQuantity(
          spec: const (0.5, '斤'),
          currentUnit: 'g',
          prefUnitName: '斤',
          unitIndex: idx,
        ),
        250,
      );
    });

    test('体积/质量不互通，回退偏好折算', () {
      expect(
        defaultRecordQuantity(
          spec: const (250, 'mL'),
          currentUnit: 'g',
          prefUnitName: '斤',
          unitIndex: index(),
        ),
        500,
      );
    });

    test('无规格时按 1 个记价偏好单位折算；同单位/不可折算为 1', () {
      const idx = <String, UnitTypeInfo>{
        '斤': UnitTypeInfo(unitType: 'mass', siFactor: 0.5),
        'g': UnitTypeInfo(unitType: 'mass', siFactor: 0.001),
        '袋': UnitTypeInfo(unitType: 'count', siFactor: null),
      };
      expect(
        defaultRecordQuantity(
          spec: null,
          currentUnit: 'g',
          prefUnitName: '斤',
          unitIndex: idx,
        ),
        500,
      );
      expect(
        defaultRecordQuantity(
          spec: null,
          currentUnit: '斤',
          prefUnitName: '斤',
          unitIndex: idx,
        ),
        1,
      );
      expect(
        defaultRecordQuantity(
          spec: null,
          currentUnit: '袋',
          prefUnitName: '斤',
          unitIndex: idx,
        ),
        1,
      );
    });

    test('索引缺失时只有同名规格可用', () {
      expect(
        defaultRecordQuantity(
          spec: const (300, 'g'),
          currentUnit: 'g',
          prefUnitName: '斤',
          unitIndex: null,
        ),
        300,
      );
      expect(
        defaultRecordQuantity(
          spec: const (300, 'g'),
          currentUnit: '斤',
          prefUnitName: '斤',
          unitIndex: null,
        ),
        1,
      );
    });
  });

  group('massJinAnnotationValue', () {
    test('整半斤才附注', () {
      expect(massJinAnnotationValue(500, 'g'), '1');
      expect(massJinAnnotationValue(250, 'g'), '0.5');
      expect(massJinAnnotationValue(1, '斤'), '1');
      expect(massJinAnnotationValue(1.5, '斤'), '1.5');
      expect(massJinAnnotationValue(1, 'kg'), '2');
      expect(massJinAnnotationValue(5, '100g'), '1');
      expect(massJinAnnotationValue(10, '两'), '1');
    });

    test('400g 等非整半斤不附注', () {
      expect(massJinAnnotationValue(400, 'g'), isNull);
      expect(massJinAnnotationValue(800, 'g'), isNull);
      expect(massJinAnnotationValue(200, 'g'), isNull);
    });

    test('非质量单位/非法值不附注', () {
      expect(massJinAnnotationValue(500, 'mL'), isNull);
      expect(massJinAnnotationValue(3, '袋'), isNull);
      expect(massJinAnnotationValue(0, 'g'), isNull);
      expect(massJinAnnotationValue(null, 'g'), isNull);
      expect(massJinAnnotationValue('abc', 'g'), isNull);
    });
  });
}
