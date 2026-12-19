/// 拍照读营养成分表的纯函数：识别结果单位 → 营养编辑器可选单位。
///
/// 与 web 端 `frontend/src/utils/nutritionLabelScan.ts` 的 `coerceNutrientUnit` 同口径：
/// 能折算就折到编辑器已有的单位（能量 kcal↔kJ、质量 kg/g/mg/µg），折不了原样返回并
/// 标记 `allowed=false`，由调用方把标签上的单位补进候选（如 IU）。
library;

/// 换算系数：1 个单位折合多少 kJ / 多少克（全部折到基准再相除）。
const Map<String, double> _energyFactorsToKj = {'kJ': 1, 'kcal': 4.184};
const Map<String, double> _massFactorsToGram = {
  'kg': 1000,
  'g': 1,
  'mg': 0.001,
  'µg': 0.000001,
};

/// 服务端规范单位用希腊字母 μ (U+03BC)，移动端营养编辑器的单位表写的是微符号 µ (U+00B5)：
/// 统一成移动端口径，否则下拉里的单位与行上的单位对不上。
String normalizeScanUnit(String unit) {
  final trimmed = unit.trim().replaceAll('μ', 'µ');
  return trimmed.isEmpty ? 'g' : trimmed;
}

class ScannedUnitFit {
  final double value;
  final String unit;
  final bool allowed;

  const ScannedUnitFit(this.value, this.unit, this.allowed);

  @override
  bool operator ==(Object other) =>
      other is ScannedUnitFit &&
      other.value == value &&
      other.unit == unit &&
      other.allowed == allowed;

  @override
  int get hashCode => Object.hash(value, unit, allowed);

  @override
  String toString() => 'ScannedUnitFit($value, $unit, allowed=$allowed)';
}

String? _targetFor(Map<String, double> factors, String from, List<String> allowed) {
  for (final candidate in allowed) {
    if (factors.containsKey(candidate)) return candidate;
  }
  return null;
}

/// 识别出的单位不在 [allowedUnits] 里时尽量折算过去；折不了原样返回 `allowed=false`。
ScannedUnitFit coerceScannedUnit(
  double value,
  String rawUnit,
  List<String> allowedUnits,
) {
  final unit = normalizeScanUnit(rawUnit);
  if (allowedUnits.contains(unit)) {
    return ScannedUnitFit(value, unit, true);
  }
  final energyFrom = _energyFactorsToKj[unit];
  if (energyFrom != null) {
    final target = _targetFor(_energyFactorsToKj, unit, allowedUnits);
    if (target != null) {
      final converted = value * (energyFrom / _energyFactorsToKj[target]!);
      return ScannedUnitFit(_clean(converted), target, true);
    }
  }
  final massFrom = _massFactorsToGram[unit];
  if (massFrom != null) {
    final target = _targetFor(_massFactorsToGram, unit, allowedUnits);
    if (target != null) {
      final converted = value * (massFrom / _massFactorsToGram[target]!);
      return ScannedUnitFit(_clean(converted), target, true);
    }
  }
  return ScannedUnitFit(value, unit, false);
}

/// 1200 mg → 1.2 g 这类换算会留下浮点噪声（0.30000000000000004），收到 10 位有效数字。
double _clean(double value) => double.parse(value.toStringAsPrecision(10));
