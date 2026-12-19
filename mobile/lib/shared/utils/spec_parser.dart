/// 商品名称规格解析：从「菠菜 300g」「牛奶 250ml」提取净含量/包装量。
///
/// 与后端 app/services/spec_parser.py、web frontend/src/utils/specParser.ts
/// 三份同族实现，改动时需同步。正向提取，供新增商品表单的规格预览使用。
library;

class ParsedSpec {
  final double amount;

  /// units 表标准单位名（g/kg/mL/L/斤/两/袋/包…），落库 spec_unit_id 时按名对号。
  final String unit;

  const ParsedSpec(this.amount, this.unit);

  @override
  bool operator ==(Object other) =>
      other is ParsedSpec && other.amount == amount && other.unit == unit;

  @override
  int get hashCode => Object.hash(amount, unit);

  @override
  String toString() => '$amount$unit';
}

final RegExp _specRegex = RegExp(
  r'(\d+(?:\.\d+)?)\s*(kg|克|千克|g|毫升|升|ml|l|斤|两|袋|包|盒|瓶|罐|枚|个|片|抽|提|箱)',
  caseSensitive: false,
);

/// 解析出的单位名 → units 表标准名（供落库 spec_unit_id 时对号）。
const Map<String, String> _canonicalUnitNames = {
  'kg': 'kg',
  '克': 'g',
  '千克': 'kg',
  'g': 'g',
  '毫升': 'mL',
  '升': 'L',
  'ml': 'mL',
  'l': 'L',
  '斤': '斤',
  '两': '两',
  '袋': '袋',
  '包': '包',
  '盒': '盒',
  '瓶': '瓶',
  '罐': '罐',
  '枚': '枚',
  '个': '个',
  '片': '片',
  '抽': '抽',
  '提': '提',
  '箱': '箱',
};

/// 按出现顺序返回名称中全部规格；「500mg」这类非食品规格单位不命中。
List<ParsedSpec> parseSpecs(String? name) {
  final text = name ?? '';
  final results = <ParsedSpec>[];
  for (final match in _specRegex.allMatches(text)) {
    final amount = double.tryParse(match.group(1) ?? '');
    final unit = _canonicalUnitNames[(match.group(2) ?? '').toLowerCase()];
    if (amount != null && unit != null) results.add(ParsedSpec(amount, unit));
  }
  return results;
}

/// 主规格：规格惯例写在名称尾部，取最后一个匹配。
ParsedSpec? primarySpec(String? name) {
  final specs = parseSpecs(name);
  return specs.isEmpty ? null : specs.last;
}

/// 剥掉名称里的全部规格片段（保留其余字符与顺序），做变体命名基底用。
String stripSpec(String? name) {
  final text = name ?? '';
  var out = text;
  for (final match in _specRegex.allMatches(text)) {
    out = out.replaceFirst(match.group(0)!, ' ');
  }
  return out.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// 名称尾部的规格后缀原文（如「300g」）；无规格时返回空串。
String lastSpecSuffix(String? name) {
  final matches = _specRegex.allMatches(name ?? '').toList();
  if (matches.isEmpty) return '';
  return (matches.last.group(0) ?? '').trim();
}
