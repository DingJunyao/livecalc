/**
 * 记价表单预填与质量数量显示的纯函数（无网络/框架依赖，可被 `node --test` 直接跑）。
 * 取数部分（fetchProductSpec / loadUnitInfoIndex）见 entityUnits.ts。
 *
 * - 记价默认数量优先级：商品规格（spec_amount/spec_unit）>「1 个记价偏好单位」
 *   折算值（偏好斤、当前单位 g → 预填 500）> 1。
 * - 质量类数量按斤附注显示（「500g（= 1 斤）」）：仅当折算后是整半斤（0.5 步长）
 *   才附注，400g 这类值自然退化为不附注；纯展示层，不改存储与计算。
 */
import { COMMON_SI_FACTORS_TO_KILOGRAMS } from '../data/localValues.ts'

export interface ProductSpecInfo {
  amount: number
  unitName: string | null
}

export interface UnitInfo {
  unitType: string | null
  /** 1 单位 = ? kg（mass/volume）；count 单位为 null */
  siFactor: number | null
}

export type UnitInfoIndex = Map<string, UnitInfo>

function roundQuantity(value: number): number {
  return Math.round(value * 1000) / 1000
}

export interface DefaultQuantityParams {
  spec: ProductSpecInfo | null
  /** 表单当前单位名（abbreviation 或 name 均可，索引双键都能命中） */
  currentUnit: string
  /** 用户记价偏好单位名（fallback 斤） */
  prefUnitName: string
  unitIndex: UnitInfoIndex | null
}

/**
 * 记价默认数量：规格（同类型可折算）>「1 个记价偏好单位」折算值 > 1。
 * 体积/质量不互通（无密度不折算）；单位索引缺失时只有「规格单位与当前单位同名」才用规格。
 */
export function defaultRecordQuantity({ spec, currentUnit, prefUnitName, unitIndex }: DefaultQuantityParams): number {
  const cur = unitIndex?.get(currentUnit)
  if (spec && spec.amount > 0) {
    if (spec.unitName === currentUnit) return roundQuantity(spec.amount)
    const specUnit = spec.unitName ? unitIndex?.get(spec.unitName) : undefined
    if (cur && specUnit && cur.unitType && cur.unitType === specUnit.unitType
        && cur.siFactor && specUnit.siFactor) {
      return roundQuantity((spec.amount * specUnit.siFactor) / cur.siFactor)
    }
  }
  const pref = unitIndex?.get(prefUnitName)
  if (cur && pref && cur.unitType && cur.unitType === pref.unitType
      && currentUnit !== prefUnitName && cur.siFactor && pref.siFactor) {
    return roundQuantity(pref.siFactor / cur.siFactor)
  }
  return 1
}

/** 质量类单位的克当量表（体积单位不加斤附注）；common 表缺的常见质量单位在此补齐。 */
const MASS_SI_FACTORS: Record<string, number> = {
  ...COMMON_SI_FACTORS_TO_KILOGRAMS,
  '100g': 0.1,
  oz: 0.0283495,
  lb: 0.453592,
}

/**
 * 质量类数量按斤附注：返回斤数文本（'1' / '0.5' / '1.5'），不满足整半斤或非质量
 * 单位时返回 null。调用方用 i18n 包一层（如「（= {value} 斤）」）。
 */
export function massJinAnnotationValue(quantity: number | string | null | undefined, unit: string | null | undefined): string | null {
  const q = Number(quantity)
  if (!Number.isFinite(q) || q <= 0) return null
  const factor = MASS_SI_FACTORS[String(unit ?? '').trim()]
  if (!factor) return null
  const jin = (q * factor * 1000) / 500
  const rounded = Math.round(jin * 2) / 2
  if (rounded < 0.5) return null
  if (Math.abs(jin - rounded) > 1e-9) return null
  return String(rounded)
}
