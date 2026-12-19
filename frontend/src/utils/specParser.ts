/**
 * 商品名称规格解析：从「菠菜 300g」「牛奶 250ml」提取净含量/包装量。
 *
 * 与后端 app/services/spec_parser.py、mobile/lib/shared/utils/spec_parser.dart
 * 三份同族实现，改动时需同步。相似度剥规格（product_similarity._SPEC_RE）只服务
 * 对比；本模块做正向提取，供新增商品表单的规格预览使用。
 */

export interface ParsedSpec {
  amount: number
  /** units 表标准单位名（g/kg/mL/L/斤/两/袋/包…），落库 spec_unit_id 时按名对号 */
  unit: string
}

const SPEC_RE = /(\d+(?:\.\d+)?)\s*(kg|克|千克|g|毫升|升|ml|l|斤|两|袋|包|盒|瓶|罐|枚|个|片|抽|提|箱)/gi

const CANONICAL_UNIT_NAMES: Record<string, string> = {
  kg: 'kg',
  克: 'g',
  千克: 'kg',
  g: 'g',
  毫升: 'mL',
  升: 'L',
  ml: 'mL',
  l: 'L',
  斤: '斤',
  两: '两',
  袋: '袋',
  包: '包',
  盒: '盒',
  瓶: '瓶',
  罐: '罐',
  枚: '枚',
  个: '个',
  片: '片',
  抽: '抽',
  提: '提',
  箱: '箱',
}

/** 按出现顺序返回名称中全部规格；「500mg」这类非食品规格单位不命中。 */
export function parseSpecs(name: string | null | undefined): ParsedSpec[] {
  const text = name || ''
  const results: ParsedSpec[] = []
  for (const match of text.matchAll(SPEC_RE)) {
    const amount = parseFloat(match[1])
    const unit = CANONICAL_UNIT_NAMES[match[2].toLowerCase()]
    if (Number.isFinite(amount) && unit) results.push({ amount, unit })
  }
  return results
}

/** 主规格：规格惯例写在名称尾部，取最后一个匹配。 */
export function primarySpec(name: string | null | undefined): ParsedSpec | null {
  const specs = parseSpecs(name)
  return specs.length ? specs[specs.length - 1] : null
}

/** 剥掉名称里的全部规格片段（保留其余字符与顺序），做变体命名基底用。 */
export function stripSpec(name: string | null | undefined): string {
  const text = name || ''
  let out = text
  for (const match of text.matchAll(SPEC_RE)) {
    out = out.replace(match[0], ' ')
  }
  return out.replace(/\s+/g, ' ').trim()
}

/** 名称尾部的规格后缀原文（如「300g」）；无规格时返回空串。 */
export function lastSpecSuffix(name: string | null | undefined): string {
  const matches = [...(name || '').matchAll(SPEC_RE)]
  return matches.length ? matches[matches.length - 1][0].trim() : ''
}
