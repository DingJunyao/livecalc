/// 记价表单预填与质量数量显示的纯函数。
/// 与 web frontend/src/utils/pricePrefill.ts 同口径，改动时需同步。
///
/// - 记价默认数量优先级：商品规格（spec_amount/spec_unit）>「1 个记价偏好单位」
///   折算值（偏好斤、当前单位 g → 预填 500）> 1。
/// - 质量类数量按斤附注显示（「500g（= 1 斤）」）：仅整半斤附注，纯展示层。
library;

/// 单位折算信息（si_factor 口径：质量→kg、体积→L；count 单位 siFactor 为 null）。
class UnitTypeInfo {
  final String? unitType;
  final double? siFactor;

  const UnitTypeInfo({this.unitType, this.siFactor});
}

/// name 与 abbreviation 双键的单位索引（/units/ 拉取后构建）。
typedef UnitInfoIndex = Map<String, UnitTypeInfo>;

double _roundQuantity(double value) =>
    (value * 1000).roundToDouble() / 1000;

/// 记价默认数量：规格（同类型可折算）>「1 个记价偏好单位」折算值 > 1。
/// 体积/质量不互通；单位索引缺失时只有「规格单位与当前单位同名」才用规格。
double defaultRecordQuantity({
  required (double amount, String unit)? spec,
  required String currentUnit,
  required String prefUnitName,
  required UnitInfoIndex? unitIndex,
}) {
  final cur = unitIndex?[currentUnit];
  if (spec != null && spec.$1 > 0) {
    if (spec.$2 == currentUnit) return _roundQuantity(spec.$1);
    final specUnit = unitIndex?[spec.$2];
    if (cur != null &&
        specUnit != null &&
        cur.unitType != null &&
        cur.unitType == specUnit.unitType &&
        cur.siFactor != null &&
        cur.siFactor! > 0 &&
        specUnit.siFactor != null &&
        specUnit.siFactor! > 0) {
      return _roundQuantity(spec.$1 * specUnit.siFactor! / cur.siFactor!);
    }
  }
  final pref = unitIndex?[prefUnitName];
  if (cur != null &&
      pref != null &&
      cur.unitType != null &&
      cur.unitType == pref.unitType &&
      currentUnit != prefUnitName &&
      cur.siFactor != null &&
      cur.siFactor! > 0 &&
      pref.siFactor != null &&
      pref.siFactor! > 0) {
    return _roundQuantity(pref.siFactor! / cur.siFactor!);
  }
  return 1;
}

/// 质量类单位的克当量表（体积单位不加斤附注）。
const Map<String, double> _massSiFactors = {
  'kg': 1,
  'g': 0.001,
  '斤': 0.5,
  '两': 0.05,
  '磅': 0.453592,
  '100g': 0.1,
  'oz': 0.0283495,
  'lb': 0.453592,
};

/// 质量类数量按斤附注：返回斤数文本（'1'/'0.5'/'1.5'），不满足整半斤或非质量
/// 单位时返回 null。调用方用 i18n 包一层（如「（= {value} 斤）」）。
String? massJinAnnotationValue(Object? quantity, String? unit) {
  final q = quantity is num
      ? quantity.toDouble()
      : quantity is String
          ? double.tryParse(quantity)
          : null;
  if (q == null || q <= 0) return null;
  final factor = _massSiFactors[(unit ?? '').trim()];
  if (factor == null) return null;
  final jin = q * factor * 1000 / 500;
  final rounded = (jin * 2).roundToDouble() / 2;
  if (rounded < 0.5) return null;
  if ((jin - rounded).abs() > 1e-9) return null;
  return rounded == rounded.roundToDouble()
      ? rounded.round().toString()
      : rounded.toString();
}
