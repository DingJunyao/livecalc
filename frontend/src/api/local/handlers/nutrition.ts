// Nutrition handler — ingredient/product nutrition data and weighted price lookups.

import { getAll, getById, putOne, getByIndex, getDb, paginate } from '../database'
import { calcNRV } from '../business/nutritionAggregator'
import { normalizeRecordToJin, MERCHANT_PRICE_STALE_MS, sortMerchantPrices } from '../business/priceNormalize'
import { LOCAL_USER_CURRENCY } from '../business/staticRates'
import { PRICE_STALE_DAYS, toLocalDayKey } from '@/utils/priceAsOf'
import type { UnitInfo, EntityOverride, DensityInfo } from '../business/unitConverter'
import { resolveImageUrl } from '@/utils/image'
import { buildRegionFilter, filterRecordsByRegion } from '../business/regionSubtree'
import { localError } from '../../../utils/localErrors'
import { getTranslationConfig } from './admin'
import { aiComplete } from '../business/mealComposer'
import {
  SCAN_RETRY_SUFFIX,
  SCAN_SYSTEM_PROMPT,
  SCAN_USER_PROMPT,
  MAX_SCAN_IMAGE_BYTES,
  bytesToBase64,
  extractJson,
  normalizeScan,
  resolveLocalScanAi,
  sniffImageType,
  type NutritionLabelScanResult,
  type NutritionLabelScanStatus,
} from '@/utils/nutritionLabelScan'
import {
  BASIC_NUTRIENT_NAMES,
  CANONICAL_ENERGY_NAME,
  ENERGY_NUTRIENT_NAMES,
  CHINESE_JIN_NAME,
} from '../../../data/localValues.ts'

/** 从 query 解析可选 region_id；null/空值表示全局。 */
function parseRegionId(value: any): number | null {
  if (value == null || value === '') return null
  const n = Number(value)
  return Number.isFinite(n) ? n : null
}

/** 按所选地区及其下级过滤价格记录（regionId == null 时原样返回）。 */
async function applyRegionFilter<T extends { merchant_id?: number | null }>(
  records: T[],
  regionId: number | null,
): Promise<T[]> {
  if (regionId == null) return records
  const regionFilter = await buildRegionFilter(regionId)
  return filterRecordsByRegion(records, regionId, regionFilter.allowedRegionIds, regionFilter.merchantRegions)
}

export async function listNutritionIngredients(_params: Record<string, string>, query?: any): Promise<any> {
  const name = query?.name || query?.search
  const lower = name?.toLowerCase()
  return paginate('ingredients', query, (i: any) => {
    if (i.is_active === false) return false
    if (lower && !i.name?.toLowerCase().includes(lower)) return false
    return true
  })
}

export async function getNutritionIngredient(params: Record<string, string>): Promise<any> {
  const id = parseInt(params.id)
  if (!Number.isFinite(id)) return { nutrition_data: [], calories: 0 }
  const ingredient = await getById('ingredients', id)
  if (!ingredient) return { nutrition_data: [], calories: 0 }
  const nutrition = await getByIndex('nutrition_data', 'by_ingredient_id', id)
  return { ...ingredient, nutrition_data: nutrition || [] }
}

export async function getIngredientNutrition(params: Record<string, string>): Promise<any> {
  const id = parseInt(params.id)
  if (!Number.isFinite(id)) return { items: [], total: 0, nutrition: { core_nutrients: {}, all_nutrients: {} } }
  const all = await getByIndex('nutrition_data', 'by_ingredient_id', id)
  // 构建前端需要的 nutrition 格式
  const coreNames = BASIC_NUTRIENT_NAMES
  const allNutrients: Record<string, any> = {}
  const coreNutrients: Record<string, any> = {}
  for (const n of all) {
    let key = n.nutrient_name || ''
    // 统一能量键名：USDA → 能量，HowToCook → 热量
    if (ENERGY_NUTRIENT_NAMES.some((name) => key.includes(name)) || key.includes('calorie') || key.includes('energy')) {
      key = CANONICAL_ENERGY_NAME
    }
    const nrpPct = calcNRV(n.nutrient_name || '', n.amount_per_100g ?? 0)
    const entry = { value: n.amount_per_100g ?? 0, unit: n.unit || 'g', nrp_pct: nrpPct }
    // 只保留第一个匹配的能量值（避免多个热量字段重复）
    if (key === CANONICAL_ENERGY_NAME && allNutrients[key]) continue
    allNutrients[key] = entry
    if (coreNames.includes(key)) coreNutrients[key] = entry
  }
  // 营养基准（「每 X 单位」）：本地库把基准记在营养素行上（同一原料同一份基准）
  const basis = all.find((row: any) => row?.reference_amount != null) ?? null
  return {
    items: all,
    total: all.length,
    reference_amount: basis?.reference_amount ?? 100,
    reference_unit: basis?.reference_unit ?? 'g',
    nutrition: {
      core_nutrients: coreNutrients,
      all_nutrients: allNutrients,
    },
  }
}

export async function getIngredientNutritionBase(params: Record<string, string>): Promise<any> {
  const id = parseInt(params.id)
  const all = await getByIndex('nutrition_data', 'by_ingredient_id', id)
  // Return per-100g base nutrition
  const result: Record<string, any> = {}
  for (const n of all) {
    result[n.nutrient_name || n.nutrient_id] = {
      value: n.amount_per_100g ?? n.value ?? 0,
      unit: n.unit,
    }
  }
  return result
}

export async function updateIngredientNutrition(params: Record<string, string>, data?: any): Promise<any> {
  const ingredientId = parseInt(params.id)
  const nutrients: any[] = Array.isArray(data?.nutrients) ? data.nutrients : (Array.isArray(data) ? data : [])

  const db = await getDb()

  // 先将前端字段名映射为数据库字段
  // 基准（「每 X 单位」）：随每行一起写，读回时取首行（与后端 reference_* 对应）
  const baseQuantity = Number(data?.base_quantity) > 0 ? Number(data.base_quantity) : 100
  const baseUnit = String(data?.base_unit ?? '').trim() || 'g'
  const mapped = nutrients.map(n => ({
    nutrient_name: n.nutrient_name || n.name || '',
    amount_per_100g: n.amount_per_100g ?? n.value ?? 0,
    unit: n.unit || 'g',
    reference_amount: baseQuantity,
    reference_unit: baseUnit,
    source: n.source || 'custom',
    is_verified: true,
    ingredient_id: ingredientId,
  })).filter(n => n.nutrient_name)

  if (mapped.length === 0) return { items: [], message: 'no nutrients' }

  // Delete-all-then-insert：编辑表单加载了全部营养素，发回的是完整列表
  const tx = db.transaction('nutrition_data', 'readwrite')
  const store = tx.store
  const existing = await store.index('by_ingredient_id').getAll(ingredientId)
  for (const item of existing) await store.delete(item.id)
  for (const n of mapped) await store.add({ ...n, created_at: new Date().toISOString() })
  await tx.done

  const created = await getByIndex('nutrition_data', 'by_ingredient_id', ingredientId)
  return { items: created }
}

export async function getLatestPrice(params: Record<string, string>, query?: any): Promise<any> {
  const id = parseInt(params.id)
  const regionId = parseRegionId(query?.region_id)
  const allProducts = await getByIndex('products', 'by_ingredient_id', id)
  const products = allProducts.filter((p: any) => p.is_active !== false)
  if (products.length === 0) {
    return { price: null, unit: null, records: 0 }
  }

  // 口径与云端 /nutrition/ingredients/{id}/latest-price 一致：
  // 每个商品取各自「最近有记录日」的均价（同日多条取均价）→ 商品间按权重
  // （用户覆盖 > price_weight > 50）加权；权重 0 排除。
  // 旧实现用「全部历史记录平均」，与本地成本计算（每商品最新价加权）不一致。
  const [units, overrides, densities] = await Promise.all([
    getAll('units') as Promise<UnitInfo[]>,
    getAll('entity_unit_overrides') as Promise<EntityOverride[]>,
    getAll('entity_densities') as Promise<DensityInfo[]>,
  ])
  const weightOverrides = (await getAll('product_weight_overrides')) as any[]

  const participants: any[] = []
  const excluded: any[] = []
  const participatingPrices: number[] = []
  // 先收集每个商品的候选（fresh = 30 天内有价），再决定参与集合
  const candidates: any[] = []
  let latestRec: any = null
  let countUnitId: number | null = null
  let anyMass = false

  for (const p of products) {
    const recs = await getByIndex('product_records', 'by_product_id', p.id)
    const active = recs.filter((r: any) => r.is_active !== false && r.price != null)
    const inRegion = await applyRegionFilter(active, regionId)
    if (inRegion.length === 0) {
      excluded.push({ product_id: p.id, name: p.name, reason: 'no_record' })
      continue
    }

    // 该商品「最近有记录日」（本地日）的全部记录
    const latest = inRegion.reduce((a: any, b: any) =>
      (b.recorded_at || '') > (a.recorded_at || '') ? b : a)
    const latestDay = toLocalDayKey(latest.recorded_at)
    const dayRecords = inRegion.filter((r: any) => toLocalDayKey(r.recorded_at) === latestDay)

    const override = weightOverrides.find((w: any) => w.product_id === p.id)
    const weight = override?.weight ?? p.price_weight ?? 50
    if (!(weight > 0)) {
      excluded.push({ product_id: p.id, name: p.name, reason: 'weight_zero' })
      continue
    }
    // 近 30 天没有价格的商品不参与综合价（与云端 excluded[reason=stale] 同规则）
    const latestTs = Date.parse(latest.recorded_at || '')
    const isStale = Number.isFinite(latestTs) && Date.now() - latestTs > PRICE_STALE_DAYS * 86400000

    const normalized = dayRecords.map((r: any) =>
      normalizeRecordToJin(r, units, overrides, densities, 'ingredient', id))
    const massPrices = normalized
      .filter((np: any) => np.unitType === 'mass' && np.pricePerJin != null)
      .map((np: any) => np.pricePerJin as number)
    const countPrices = normalized
      .filter((np: any) => np.unitType === 'count')
      .map((np: any) => np.rawUnitPrice)
    const prices = massPrices.length > 0 ? massPrices : countPrices
    if (prices.length === 0) {
      excluded.push({ product_id: p.id, name: p.name, reason: 'no_record' })
      continue
    }
    if (massPrices.length > 0) {
      anyMass = true
    } else if (countUnitId == null) {
      countUnitId = dayRecords[0]?.standard_unit_id ?? dayRecords[0]?.unit_id ?? null
    }

    const unitPrice = prices.reduce((a: number, b: number) => a + b, 0) / prices.length
    candidates.push({
      isStale,
      product_id: p.id,
      name: p.name,
      weight: Number(weight),
      weight_source: override ? 'override' : 'global',
      unit_price: Math.round(unitPrice * 10000) / 10000,
      unit_price_raw: unitPrice,
      record_count: dayRecords.length,
      latest,
    })
  }

  // 30 天参与上限；全部商品都超期时放开（宁可显示旧价格，也不能没有价格）
  const freshCandidates = candidates.filter((c: any) => !c.isStale)
  const chosen = freshCandidates.length > 0 ? freshCandidates : candidates
  for (const c of chosen) {
    participants.push({
      product_id: c.product_id,
      name: c.name,
      weight: c.weight,
      weight_source: c.weight_source,
      unit_price: c.unit_price,
      record_count: c.record_count,
    })
    participatingPrices.push(c.unit_price_raw)
    if (!latestRec || (c.latest.recorded_at || '') > (latestRec.recorded_at || '')) {
      latestRec = c.latest
    }
  }
  for (const c of candidates) {
    if (!chosen.includes(c)) {
      excluded.push({ product_id: c.product_id, name: c.name, reason: 'stale' })
    }
  }

  if (participants.length === 0) {
    return { average_price: null, unit: null, records: 0, participants: [], excluded, mode: 'none' }
  }

  const totalWeight = participants.reduce((s, p) => s + p.weight, 0)
  const weightedSum = participants.reduce((s, p) => s + p.unit_price * p.weight, 0)
  const average = totalWeight > 0 ? weightedSum / totalWeight : null
  const round4 = (v: number) => Math.round(v * 10000) / 10000
  const countUnit = countUnitId != null ? units.find((u: UnitInfo) => u.id === countUnitId) : undefined

  return {
    average_price: average == null ? null : round4(average),
    unit: anyMass ? CHINESE_JIN_NAME : (countUnit?.name || CHINESE_JIN_NAME),
    min_price: round4(Math.min(...participatingPrices)),
    max_price: round4(Math.max(...participatingPrices)),
    records: participants.reduce((s, p) => s + p.record_count, 0),
    latest_record: latestRec || null,
    latest_date: latestRec?.recorded_at ?? null,
    participants,
    excluded,
    mode: participants.length === 1 ? 'single' : 'weighted',
    stale_relaxed: freshCandidates.length === 0 && candidates.length > 0,
  }
}

export async function getLatestPriceByMerchant(params: Record<string, string>, query?: any): Promise<any> {
  // 各商家最新一条价格（折算到斤，无法折算回退记录单价）。
  // normalizeRecordToJin 已按 exchange_rate 折算到用户币种（与云端
  // record_price_in_user_currency 同口径），currency 相应用用户币种而非记录原币。
  // 陈旧记录（>30 天）排到最后、置 is_stale 且不参与最低价比较（对齐云端端点语义）。
  const id = parseInt(params.id)
  if (!Number.isFinite(id)) return { prices: [], unit: null }
  const regionId = parseRegionId(query?.region_id)
  const products = await getByIndex('products', 'by_ingredient_id', id)

  const [units, overrides, densities] = await Promise.all([
    getAll('units') as Promise<UnitInfo[]>,
    getAll('entity_unit_overrides') as Promise<EntityOverride[]>,
    getAll('entity_densities') as Promise<DensityInfo[]>,
  ])

  // 该原料全部商品记录中，每商家保留最新一条
  const latestByMerchant = new Map<number, any>()
  for (const p of products) {
    const records = await getByIndex('product_records', 'by_product_id', p.id)
    const recordsInRegion = await applyRegionFilter(records, regionId)
    for (const rec of recordsInRegion) {
      if (!rec.merchant_id) continue
      const prev = latestByMerchant.get(rec.merchant_id)
      if (!prev || (rec.recorded_at || '') > (prev.recorded_at || '')) {
        latestByMerchant.set(rec.merchant_id, rec)
      }
    }
  }

  const staleBefore = Date.now() - MERCHANT_PRICE_STALE_MS
  const prices = Array.from(latestByMerchant.values()).map((r: any) => {
    const np = normalizeRecordToJin(r, units, overrides, densities, 'ingredient', id)
    const ts = r.recorded_at ? Date.parse(r.recorded_at) : NaN
    return {
      merchant_id: r.merchant_id,
      merchant_name: r.merchant_name || '',
      price: Math.round((np.pricePerJin ?? np.rawUnitPrice) * 100) / 100,
      currency: LOCAL_USER_CURRENCY,
      unit: CHINESE_JIN_NAME,
      recorded_at: r.recorded_at ?? null,
      is_stale: Number.isFinite(ts) && ts < staleBefore,
      product_name: r.product_name || '',
    }
  })

  sortMerchantPrices(prices)
  return { prices, unit: CHINESE_JIN_NAME }
}

export async function getProductWeights(params: Record<string, string>): Promise<any> {
  const id = parseInt(params.id)
  const products = await getByIndex('products', 'by_ingredient_id', id)
  const productIds = products.map((p: any) => p.id)

  const result: any[] = []
  for (const pid of productIds) {
    const overrides = await getByIndex('product_weight_overrides', 'by_product_id', pid)
    const product = products.find((p: any) => p.id === pid)
    result.push({
      product_id: pid,
      product_name: product?.name || '',
      weight: product?.price_weight ?? 50,
      my_weight: overrides.length > 0 ? overrides[0].weight : null,
    })
  }
  return { items: result, total: result.length }
}

export async function getProductNutrition(params: Record<string, string>): Promise<any> {
  const id = parseInt(params.id)
  const product = await getById('products', id)
  if (!product) throw localError('productNotFound', 404, { id })

  // Mixin 机制：从原料营养数据为基础，用 custom_nutrition_data 覆盖
  let baseNutrients: any[] = []
  if (product.ingredient_id) {
    baseNutrients = await getByIndex('nutrition_data', 'by_ingredient_id', product.ingredient_id)
  }

  // 构建基础营养映射
  const coreNames = BASIC_NUTRIENT_NAMES
  const allNutrients: Record<string, any> = {}
  const coreNutrients: Record<string, any> = {}
  for (const n of baseNutrients) {
    let key = n.nutrient_name || ''
    // 统一能量键名
    if (ENERGY_NUTRIENT_NAMES.some((name) => key.includes(name)) || key.includes('calorie') || key.includes('energy')) {
      key = CANONICAL_ENERGY_NAME
    }
    if (key === CANONICAL_ENERGY_NAME && allNutrients[key]) continue
    const nrpPct = calcNRV(n.nutrient_name || '', n.amount_per_100g ?? 0)
    const entry = { value: n.amount_per_100g ?? 0, unit: n.unit || 'g', nrp_pct: nrpPct }
    allNutrients[key] = entry
    if (coreNames.includes(key)) coreNutrients[key] = entry
  }

  // 商品独立营养 > 规格组共享营养 > 原料
  let ownNutrition = product.custom_nutrition_data || null
  let source = ownNutrition ? 'product' : 'ingredient'
  let specGroup: any = null
  if (!ownNutrition && product.spec_group_id) {
    specGroup = await getById('product_spec_groups', product.spec_group_id)
    if (specGroup && specGroup.is_active !== false && specGroup.custom_nutrition_data) {
      ownNutrition = specGroup.custom_nutrition_data
      source = 'spec_group'
    }
  }

  // 用有效覆盖数据（mixin）
  if (ownNutrition) {
    const cnd = ownNutrition
    let customItems: any[] = []
    if (Array.isArray(cnd)) customItems = cnd
    else if (cnd?.items) customItems = cnd.items
    else if (cnd?.nutrients) customItems = cnd.nutrients

    for (const n of customItems) {
      const key = n.nutrient_name || n.name || ''
      if (!key) continue
      const val = n.amount_per_100g ?? n.value ?? 0
      const nrpPct = calcNRV(key, val)
      const entry = { value: val, unit: n.unit || n.unit_name || 'g', nrp_pct: nrpPct }
      allNutrients[key] = entry
      if (coreNames.includes(key)) coreNutrients[key] = entry
    }
  }

  // 构建 custom_nutrition_data（前端编辑表单需要区分哪些是用户自定义的）
  const customAll: Record<string, any> = {}
  const customCore: Record<string, any> = {}
  if (ownNutrition) {
    const cnd = ownNutrition
    let customItems: any[] = []
    if (Array.isArray(cnd)) customItems = cnd
    else if (cnd?.items) customItems = cnd.items
    else if (cnd?.nutrients) customItems = cnd.nutrients
    for (const n of customItems) {
      const key = n.nutrient_name || n.name || ''
      if (!key) continue
      const val = n.amount_per_100g ?? n.value ?? 0
      const entry = { value: val, unit: n.unit || n.unit_name || 'g' }
      customAll[key] = entry
      if (coreNames.includes(key)) customCore[key] = entry
    }
  }

  const customRef = ownNutrition && !Array.isArray(ownNutrition) ? ownNutrition : null
  const customRefAmount = Number(customRef?.reference_amount)
  const customRefUnit = String(customRef?.reference_unit ?? '').trim()

  return {
    items: Object.entries(allNutrients).map(([k, v]) => ({ nutrient_name: k, ...v })),
    total: Object.keys(allNutrients).length,
    source,
    product_custom_nutrition_data: product.custom_nutrition_data || null,
    has_product_override: !!product.custom_nutrition_data,
    spec_group_id: product.spec_group_id ?? null,
    spec_group_name: specGroup?.name ?? null,
    reference_amount: customRefAmount > 0 ? customRefAmount : 100,
    reference_unit: customRefUnit || 'g',
    nutrition: { core_nutrients: coreNutrients, all_nutrients: allNutrients },
    custom_nutrition_data: {
      core_nutrients: customCore,
      all_nutrients: customAll,
      ...(customRefAmount > 0
        ? { reference_amount: customRefAmount, reference_unit: customRefUnit || 'g' }
        : {}),
    },
  }
}

export async function updateProductNutrition(params: Record<string, string>, data?: any): Promise<any> {
  const id = parseInt(params.id)
  const product = await getById('products', id)
  if (!product) throw localError('productNotFound', 404, { id })

  // 提取自定义营养素数据
  let customData: any = null
  if (data === null || data === undefined) {
    // 显式 null = 清除自定义覆盖，完全回退到原料营养
    customData = null
  } else {
    const nutrients = data?.nutrients || data
    if (Array.isArray(nutrients) && nutrients.length > 0) {
      // 基准（「每 X 单位」）与营养素一起存：{items, reference_amount, reference_unit}
      // 基准为默认 100 g 时保持老形状（纯数组），兼容既有本地数据与其它读取方
      const baseQuantity = Number(data?.base_quantity) > 0 ? Number(data.base_quantity) : 100
      const baseUnit = String(data?.base_unit ?? '').trim() || 'g'
      customData = baseQuantity === 100 && baseUnit === 'g'
        ? nutrients
        : { items: nutrients, reference_amount: baseQuantity, reference_unit: baseUnit }
    }
    // 空数组 = 清除覆盖，回退到原料
  }

  await putOne('products', {
    ...product,
    id,
    custom_nutrition_data: customData,
    updated_at: new Date().toISOString(),
  })
  return { ok: true }
}

export async function searchNutrition(_params: Record<string, string>, query?: any): Promise<any> {
  const q = query?.q || query?.name || ''
  if (!q) return { items: [], total: 0 }

  const lower = q.toLowerCase()
  const ingredients = await getAll('ingredients')
  const matched = ingredients.filter(
    (i: any) =>
      i.is_active !== false &&
      (i.name?.toLowerCase().includes(lower) ||
        (Array.isArray(i.aliases) && i.aliases.some((a: string) => a.toLowerCase().includes(lower)))),
  )
  return { items: matched, total: matched.length }
}

export async function getIngredientRecipes(params: Record<string, string>, query?: any): Promise<any> {
  const id = parseInt(params.id)
  if (!Number.isFinite(id)) return { items: [], total: 0 }

  const skip = parseInt(query?.skip) || 0
  const limit = parseInt(query?.limit) || 50

  // 查含该原料的菜谱关联，按 recipe_id 去重后取菜谱详情
  const ris = await getByIndex('recipe_ingredients', 'by_ingredient_id', id)
  const recipeIds = [...new Set(ris.map((r: any) => r.recipe_id))]

  const items: any[] = []
  for (const rid of recipeIds) {
    const rec = await getById('recipes', rid)
    if (!rec || rec.is_active === false) continue
    items.push({
      id: rec.id,
      name: rec.name,
      images: rec.images || [],
      image_urls: (rec.images || []).map(resolveImageUrl),
      category: rec.category,
      difficulty: rec.difficulty,
      servings: rec.servings,
      // local 模式单用户，菜谱可见性与发布无关；缺字段时按公开处理，避免误标「未发布」
      is_public: rec.is_public ?? true,
    })
  }
  return { items: items.slice(skip, skip + limit), total: items.length }
}

// ============================================================
// 拍照读营养成分表（AI vision）
// ============================================================

/** GET /nutrition/scan-label：本地模式下能否拍照识别（浏览器可直连的 provider 已配置）。
 *  本地模式是用户自己的密钥直连，不设每日上限。 */
export async function getNutritionScanStatus(): Promise<NutritionLabelScanStatus> {
  const cfg = await getTranslationConfig()
  const unavailable = { available: false, method: 'rule', provider: null, remaining: null }
  if (cfg?.nutrition_scan?.enabled === false) return { ...unavailable, reason: 'scope_disabled' }
  const ai = resolveLocalScanAi(cfg)
  if (!ai) return { ...unavailable, reason: 'not_configured' }
  return { available: true, reason: null, method: 'user_ai', provider: ai.provider, remaining: null }
}

/** POST /nutrition/scan-label：识别一张营养成分表图片（只识别不落库）。
 *  归一化规则与云端后端同一套（utils/nutritionLabelScan.ts），失败重试一次。 */
export async function scanNutritionLabel(_params: Record<string, string>, data?: any): Promise<NutritionLabelScanResult> {
  const cfg = await getTranslationConfig()
  if (cfg?.nutrition_scan?.enabled === false) throw localError('nutritionScanDisabled', 403)
  const ai = resolveLocalScanAi(cfg)
  if (!ai) throw localError('nutritionScanUnavailable', 503)

  const file: Blob | null = data instanceof FormData ? (data.get('file') as Blob | null) : null
  const bytes = new Uint8Array((await file?.arrayBuffer()) || new ArrayBuffer(0))
  const mediaType = sniffImageType(bytes)
  if (!mediaType) throw localError('nutritionScanBadImage', 400)
  if (bytes.byteLength > MAX_SCAN_IMAGE_BYTES) {
    throw localError('nutritionScanTooLarge', 413, { max: MAX_SCAN_IMAGE_BYTES / (1024 * 1024) })
  }
  const images = [{ mediaType, base64: bytesToBase64(bytes) }]

  for (let attempt = 0; attempt < 2; attempt += 1) {
    let text: string
    try {
      text = await aiComplete(
        ai.provider, ai, SCAN_SYSTEM_PROMPT,
        SCAN_USER_PROMPT + (attempt ? SCAN_RETRY_SUFFIX : ''),
        ai.timeoutSeconds * 1000, images,
      )
    } catch {
      throw localError('nutritionScanFailed', 502)
    }
    const raw = extractJson(text)
    if (!raw) continue
    if (!Array.isArray(raw.nutrients) && raw.error) {
      throw localError('nutritionScanNoLabel', 422)
    }
    const result = normalizeScan(raw)
    if (result.nutrients.length) return { ...result, method: 'user_ai', provider: ai.provider }
  }
  throw localError('nutritionScanFailed', 502)
}
