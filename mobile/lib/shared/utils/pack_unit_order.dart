/// 包装单位（商品本身的单位：袋/包/盒…）下拉排序。
/// 与 web frontend/src/utils/unitOptions.ts sortPackUnitOptions 同口径。
library;

/// 常用包装单位优先级（袋/包/盒/瓶/罐/箱/桶/提…在前），其余按名称排后面。
const List<String> _packUnitPriority = [
  '袋', '包', '盒', '瓶', '罐', '箱', '桶', '提',
  '条', '个', '只', '片', '枚', '根', '把', '块', '张', '份',
];

/// 常用包装单位优先（41 个 count 单位里「袋」原本排第 13、「包」第 33，
/// 纯手选很难找）；未命中的按名称排序，稳定可预期。
List<T> sortPackUnitOptions<T extends Object>(List<T> options, String Function(T) nameOf) {
  int rank(String name) {
    final idx = _packUnitPriority.indexOf(name);
    return idx == -1 ? _packUnitPriority.length : idx;
  }

  return [...options]..sort((a, b) {
      final diff = rank(nameOf(a)) - rank(nameOf(b));
      return diff != 0 ? diff : nameOf(a).compareTo(nameOf(b));
    });
}
