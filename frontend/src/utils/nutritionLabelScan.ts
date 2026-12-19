/**
 * 拍照读营养成分表：模型输出解析与归一化（纯函数）+ 套进营养编辑器的小工具。
 *
 * 规则与后端 app/services/nutrition_label_scan.py 是同一套：云端模式在服务端归一化，
 * 本模块的解析只在本地（离线）模式下使用，提示词两端保持一致。
 * 本文件里的中文是模型提示词与标签项目名词表（数据，不是界面文案），不参与 i18n 扫描。
 */

export interface ScannedNutrient {
  /** 与营养素定义表一致的稳定 key；标签上不认识的项目为 null（按名称建自定义行） */
  key: string | null
  /** 规范中文名（key 已知）或标签原文 */
  name: string
  value: number
  unit: string
  raw_name: string
}

export type ScanWarning =
  | { code: 'value_unreadable'; name: string }
  | { code: 'unit_unknown'; name: string; unit: string }
  | { code: 'duplicate'; name: string }
  | { code: 'bound'; name: string; bound: string; value: number }
  | { code: 'unreadable'; name: string }
  | { code: 'basis_fallback' }

export interface NutritionLabelScanResult {
  nutrients: ScannedNutrient[]
  basis: { amount: number; unit: string }
  product_name: string | null
  warnings: ScanWarning[]
  method: string
  provider: string
}

export interface NutritionLabelScanStatus {
  available: boolean
  reason: string | null
  method: string
  provider: string | null
  remaining: number | null
}

export const SCAN_SYSTEM_PROMPT = `你是食品营养成分表识别助手。用户上传一张预包装食品的营养成分表照片，你要把表里的内容原样转写成 JSON。
规则：
1. 只转写图片里真实印有的数字，不要推算、不要换算单位、不要补充表里没有的项目；看不清或被遮挡的数值填 null，并把项目名写进 unreadable。
2. 表里有多列（如「每 100 g」与「每份」）时，取「每 100 g / 每 100 mL」那一列；没有这一列才取第一列，并把该列的基准写进 basis。
3. basis 是数值对应的基准：amount 为数字，unit 用 g、mL、L、kg、mg 之一；表头写「每份」且给出克数（如「每份（30 g）」）时取该克数；拿不到基准时 amount 填 100、unit 填 g。
4. nutrients 每项的 name 照抄表里的项目名（保留原文，如「能量」「蛋白质」「饱和脂肪（酸）」），value 为纯数字（不带单位），unit 照抄表里的单位写法（如 kJ、kcal、g、mg、μg）。
5. NRV% 一列不用转写；同一项目只输出一次。
6. 图片里没有营养成分表（或不是食品标签）时只输出 {"error": "no_label"}。
只输出一个 JSON 对象，不要 markdown 代码块、不要解释：
{"product_name": "包装上的食品名或 null", "basis": {"amount": 100, "unit": "g"}, "nutrients": [{"name": "能量", "value": 1822, "unit": "kJ"}], "unreadable": []}`

export const SCAN_USER_PROMPT = '请识别这张图片里的营养成分表。'

export const SCAN_RETRY_SUFFIX =
  '\n\n上一次输出不是合法 JSON，或其中没有可识别的营养成分。请重新仔细查看图片，只输出 JSON 对象。'

const MAX_NUTRIENTS = 40

// 营养成分表（GB 28050）常见项目名 + 进口标签英文 → 稳定 key（与后端词表一致）
const LABEL_TO_KEY: Record<string, string> = {
  能量: 'energy', 热量: 'energy', energy: 'energy', calories: 'energy', calorie: 'energy',
  蛋白质: 'protein', protein: 'protein',
  脂肪: 'fat', 总脂肪: 'fat', fat: 'fat', totalfat: 'fat',
  饱和脂肪酸: 'saturated_fat', saturatedfat: 'saturated_fat', saturatedfattyacids: 'saturated_fat',
  单不饱和脂肪酸: 'monounsaturated_fat', monounsaturatedfat: 'monounsaturated_fat',
  多不饱和脂肪酸: 'polyunsaturated_fat', polyunsaturatedfat: 'polyunsaturated_fat',
  反式脂肪酸: 'trans_fat', transfat: 'trans_fat', fattyacidstotaltrans: 'trans_fat',
  胆固醇: 'cholesterol', cholesterol: 'cholesterol',
  碳水化合物: 'carbohydrate', 总碳水化合物: 'carbohydrate',
  carbohydrate: 'carbohydrate', totalcarbohydrate: 'carbohydrate', carbs: 'carbohydrate',
  糖: 'sugar', 总糖: 'sugar', 糖分: 'sugar',
  sugar: 'sugar', sugars: 'sugar', totalsugars: 'sugar',
  膳食纤维: 'fiber', 纤维: 'fiber',
  dietaryfiber: 'fiber', fiber: 'fiber', fibre: 'fiber', dietaryfibre: 'fiber',
  钠: 'sodium', sodium: 'sodium',
  钾: 'potassium', potassium: 'potassium',
  钙: 'calcium', calcium: 'calcium',
  铁: 'iron', iron: 'iron',
  锌: 'zinc', zinc: 'zinc',
  磷: 'phosphorus', phosphorus: 'phosphorus',
  镁: 'magnesium', magnesium: 'magnesium',
  铜: 'copper', copper: 'copper',
  锰: 'manganese', manganese: 'manganese',
  硒: 'selenium', selenium: 'selenium',
  碘: 'iodine', iodine: 'iodine',
  氟: 'fluoride_f', fluoride: 'fluoride_f',
  维生素a: 'vitamin_a_rae', 维a: 'vitamin_a_rae', va: 'vitamin_a_rae',
  vitamina: 'vitamin_a_rae', retinol: 'vitamin_a_rae',
  维生素c: 'vitamin_c', 维c: 'vitamin_c', vc: 'vitamin_c',
  vitaminc: 'vitamin_c', 抗坏血酸: 'vitamin_c', ascorbicacid: 'vitamin_c',
  维生素b1: 'vitamin_b1', vb1: 'vitamin_b1', vitaminb1: 'vitamin_b1',
  硫胺素: 'vitamin_b1', thiamin: 'vitamin_b1', thiamine: 'vitamin_b1',
  维生素b2: 'vitamin_b2', vb2: 'vitamin_b2', vitaminb2: 'vitamin_b2',
  核黄素: 'vitamin_b2', riboflavin: 'vitamin_b2',
  维生素b3: 'niacin', vb3: 'niacin', niacin: 'niacin', 烟酸: 'niacin',
  维生素b5: 'pantothenic_acid', 泛酸: 'pantothenic_acid', pantothenicacid: 'pantothenic_acid',
  维生素b6: 'vitamin_b6', vb6: 'vitamin_b6', vitaminb6: 'vitamin_b6',
  维生素b12: 'vitamin_b12', vb12: 'vitamin_b12', vitaminb12: 'vitamin_b12',
  维生素d: 'vitamin_d', vd: 'vitamin_d', vitamind: 'vitamin_d',
  维生素d2: 'vitamin_d2', vitamind2: 'vitamin_d2',
  维生素d3: 'vitamin_d3', vitamind3: 'vitamin_d3',
  维生素e: 'vitamin_e', ve: 'vitamin_e', vitamine: 'vitamin_e',
  生育酚: 'vitamin_e', 'α-生育酚': 'vitamin_e', tocopherol: 'vitamin_e',
  维生素k: 'vitamin_k', vk: 'vitamin_k', vitamink: 'vitamin_k',
  维生素k1: 'vitamin_k1', vitamink1: 'vitamin_k1',
  维生素k2: 'vitamin_k2', vitamink2: 'vitamin_k2',
  叶酸: 'folate', folate: 'folate', folicacid: 'folate',
  生物素: 'biotin', biotin: 'biotin',
  水分: 'water', water: 'water',
  咖啡因: 'caffeine', caffeine: 'caffeine',
}

// 稳定 key → 中文规范名（与移动端营养编辑器的行标签词表一致）
export const SCAN_KEY_LABELS: Record<string, string> = {
  energy: '能量', protein: '蛋白质', fat: '脂肪', saturated_fat: '饱和脂肪',
  monounsaturated_fat: '单不饱和脂肪', polyunsaturated_fat: '多不饱和脂肪',
  trans_fat: '反式脂肪', cholesterol: '胆固醇', carbohydrate: '碳水化合物', sugar: '糖',
  fiber: '膳食纤维', sodium: '钠', potassium: '钾', calcium: '钙', iron: '铁', zinc: '锌',
  phosphorus: '磷', magnesium: '镁', copper: '铜', manganese: '锰', selenium: '硒',
  iodine: '碘', fluoride_f: '氟', vitamin_a_rae: '维生素A', vitamin_c: '维生素C',
  vitamin_b1: '维生素B1', vitamin_b2: '维生素B2', niacin: '烟酸',
  pantothenic_acid: '泛酸', vitamin_b6: '维生素B6', vitamin_b12: '维生素B12',
  vitamin_d: '维生素D', vitamin_d2: '维生素D2', vitamin_d3: '维生素D3',
  vitamin_e: '维生素E', vitamin_k: '维生素K', vitamin_k1: '维生素K1', vitamin_k2: '维生素K2',
  folate: '叶酸', biotin: '生物素', water: '水分', caffeine: '咖啡因',
}

const UNIT_ALIASES: Record<string, string> = {
  kj: 'kJ', 千焦: 'kJ', 千焦耳: 'kJ', j: 'J', 焦耳: 'J',
  kcal: 'kcal', 千卡: 'kcal', 大卡: 'kcal', 千卡路里: 'kcal',
  卡: 'kcal', 卡路里: 'kcal', cal: 'kcal', calorie: 'kcal', calories: 'kcal',
  g: 'g', 克: 'g', 公克: 'g', gram: 'g', grams: 'g',
  mg: 'mg', 毫克: 'mg',
  'μg': 'μg', ug: 'μg', mcg: 'μg', 微克: 'μg',
  kg: 'kg', 千克: 'kg', 公斤: 'kg',
  ml: 'mL', 毫升: 'mL', l: 'L', 升: 'L', 公升: 'L',
  iu: 'IU', 国际单位: 'IU',
}
// 罕见单位折到通行单位：焦耳 → 千焦
const UNIT_FACTORS: Record<string, { target: string; factor: number }> = {
  J: { target: 'kJ', factor: 0.001 },
}

const BASIS_UNITS = new Set(['g', 'mg', 'kg', 'mL', 'L'])
const BASIS_TEXT_RE = /(\d+(?:\.\d+)?)\s*(mg|kg|g|ml|mL|ML|l|L|克|毫克|千克|公斤|毫升|升)/
const BOUND_PREFIXES = ['<=', '>=', '<', '≤', '＜', '低于', '不高于', '少于']

const VALUE_WITH_UNIT_RE =
  /^(?:(<=|>=|[<>≤≥＜＜]|不高于|不低于|低于|少于|大约|约))?\s*([\d.,]+)\s*([A-Za-zμµ]+|克|毫克|微克|千克|公斤|毫升|千焦|千卡|焦耳)?\s*$/
const DECIMAL_RE = /^(?:\d+(?:\.\d+)?|\.\d+)$/
const THOUSANDS_RE = /^\d{1,3}(,\d{3})+$/

function parseDecimal(text: string): number | null {
  let value = text
  if (value.includes(',')) {
    value = THOUSANDS_RE.test(value) ? value.replace(/,/g, '') : value.replace(',', '.')
  }
  if (!DECIMAL_RE.test(value)) return null
  const parsed = Number(value)
  return Number.isFinite(parsed) ? parsed : null
}

/** 数值 → { value, bound（≤ / < 等限定符）, inlineUnit（并写在数值里的单位）} */
function toNumber(raw: unknown): { value: number | null; bound: string | null; inlineUnit: string | null } {
  const none = { value: null, bound: null, inlineUnit: null }
  if (raw === null || raw === undefined || typeof raw === 'boolean') return none
  if (typeof raw === 'number') return Number.isFinite(raw) ? { value: raw, bound: null, inlineUnit: null } : none
  const text = String(raw).trim()
  if (!text) return none
  const match = VALUE_WITH_UNIT_RE.exec(text)
  let num: string
  let bound: string | null
  let inlineUnit: string | null
  if (match) {
    num = match[2]
    bound = match[1] ?? null
    inlineUnit = match[3] ?? null
  } else {
    num = text
    bound = null
    inlineUnit = null
    for (const prefix of BOUND_PREFIXES) {
      if (num.startsWith(prefix)) {
        bound = prefix
        num = num.slice(prefix.length).trim()
        break
      }
    }
  }
  const value = parseDecimal(num)
  if (value === null) return none
  return { value, bound, inlineUnit }
}

function normLabel(raw: string): string {
  return (raw || '')
    .trim()
    .toLowerCase()
    .replace(/（/g, '(')
    .replace(/）/g, ')')
    .replace(/\s+/g, '')
    .replace('(酸)', '酸')
}

/** 项目名 → 稳定 key + 中文规范名；不认识返回 null */
export function canonicalNutrient(name: string): { key: string; name: string } | null {
  const norm = normLabel(name)
  if (!norm) return null
  let key = LABEL_TO_KEY[norm]
  if (!key && norm.includes('(')) key = LABEL_TO_KEY[norm.replace(/\([^)]*\)/g, '')]
  return key ? { key, name: SCAN_KEY_LABELS[key] ?? name.trim() } : null
}

/** 单位写法 → 规范单位；不认识返回 null */
export function canonicalUnit(raw: unknown): string | null {
  const text = String(raw ?? '')
    .trim()
    .toLowerCase()
    .replace(/\s+/g, '')
    .replace(/µ/g, 'μ')
  return UNIT_ALIASES[text] ?? null
}

function normalizeBasis(raw: unknown): { basis: { amount: number; unit: string }; fallback: boolean } {
  const fallback = { basis: { amount: 100, unit: 'g' }, fallback: true }
  let amount: number | null = null
  let unit: string | null = null
  if (raw && typeof raw === 'object') {
    const parsed = toNumber((raw as Record<string, unknown>).amount)
    amount = parsed.value
    unit = canonicalUnit((raw as Record<string, unknown>).unit || parsed.inlineUnit)
  } else if (typeof raw === 'string') {
    const match = BASIS_TEXT_RE.exec(raw)
    if (match) {
      amount = parseDecimal(match[1])
      unit = canonicalUnit(match[2])
    }
  }
  if (amount === null || amount <= 0 || unit === null || !BASIS_UNITS.has(unit)) return fallback
  return { basis: { amount, unit }, fallback: false }
}

/** 从模型输出里取出第一个 JSON 对象（容忍 ``` 代码块与前后多余文字） */
export function extractJson(text: unknown): Record<string, unknown> | null {
  if (text && typeof text === 'object' && !Array.isArray(text)) return text as Record<string, unknown>
  if (typeof text !== 'string' || !text.trim()) return null
  const source = text.trim()
  try {
    const parsed = JSON.parse(source)
    if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) return parsed
  } catch {
    // 继续按括号配对找
  }
  for (const candidate of balancedObjects(source)) {
    try {
      const parsed = JSON.parse(candidate)
      if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) return parsed
    } catch {
      // 不是合法 JSON，看下一个
    }
  }
  return null
}

/** 按括号配对（跳过字符串内的括号）产出每个顶层 {…} 子串 */
function* balancedObjects(source: string): Generator<string> {
  for (let start = source.indexOf('{'); start !== -1; start = source.indexOf('{', start + 1)) {
    let depth = 0
    let inString = false
    let escaped = false
    for (let index = start; index < source.length; index += 1) {
      const char = source[index]
      if (inString) {
        if (escaped) escaped = false
        else if (char === '\\') escaped = true
        else if (char === '"') inString = false
        continue
      }
      if (char === '"') inString = true
      else if (char === '{') depth += 1
      else if (char === '}') {
        depth -= 1
        if (depth === 0) {
          yield source.slice(start, index + 1)
          break
        }
      }
    }
  }
}

function textOf(raw: unknown, limit = 100): string | null {
  if (typeof raw !== 'string') return null
  const value = raw.replace(/\s+/g, ' ').trim()
  return value.slice(0, limit) || null
}

/** 模型输出的 JSON → 结构化识别结果（与后端 normalize_scan 同规则） */
export function normalizeScan(raw: Record<string, unknown>): NutritionLabelScanResult {
  const warnings: ScanWarning[] = []
  const nutrients: ScannedNutrient[] = []
  const seen = new Set<string>()

  const items = Array.isArray(raw.nutrients) ? raw.nutrients : []
  for (const item of items.slice(0, MAX_NUTRIENTS)) {
    if (!item || typeof item !== 'object') continue
    const record = item as Record<string, unknown>
    const name = textOf(record.name, 40)
    if (!name) continue
    const { value: parsed, bound, inlineUnit } = toNumber(record.value)
    if (parsed === null || parsed < 0) {
      warnings.push({ code: 'value_unreadable', name })
      continue
    }
    let value = parsed
    let unit = canonicalUnit(record.unit || inlineUnit)
    if (unit === null) {
      warnings.push({ code: 'unit_unknown', name, unit: String(record.unit ?? '') })
      continue
    }
    if (UNIT_FACTORS[unit]) {
      value *= UNIT_FACTORS[unit].factor
      unit = UNIT_FACTORS[unit].target
    }

    const canonical = canonicalNutrient(name)
    const identity = canonical ? canonical.key : `name:${normLabel(name)}`
    if (seen.has(identity)) {
      warnings.push({ code: 'duplicate', name })
      continue
    }
    seen.add(identity)

    nutrients.push({ key: canonical?.key ?? null, name: canonical?.name ?? name, value, unit, raw_name: name })
    if (bound) warnings.push({ code: 'bound', name, bound, value })
  }

  if (Array.isArray(raw.unreadable)) {
    for (const entry of raw.unreadable) {
      const label = textOf(entry && typeof entry === 'object' ? (entry as Record<string, unknown>).name : entry, 40)
      if (label) warnings.push({ code: 'unreadable', name: label })
    }
  }

  const { basis, fallback } = normalizeBasis(raw.basis)
  if (fallback) warnings.push({ code: 'basis_fallback' })

  return { nutrients, basis, product_name: textOf(raw.product_name), warnings, method: '', provider: '' }
}

// ---- 套进营养编辑器 ----

// 换算系数 = 1 个单位折合多少 kJ / 多少克
const ENERGY_FACTORS: Record<string, number> = { kJ: 1, kcal: 4.184 }
const MASS_FACTORS: Record<string, number> = { kg: 1000, g: 1, mg: 0.001, 'μg': 0.000001 }

/**
 * 识别出的单位不在该营养素的可选单位里时尽量折算过去（能量 kcal↔kJ、质量 kg/g/mg/μg），
 * 折不了就原样返回并标记 allowed=false，由调用方把这个单位补进候选。
 * 能量保持标签上的写法（kJ 就填 kJ），方便对照包装核对，不替用户换算。
 */
export function coerceNutrientUnit(
  value: number,
  unit: string,
  allowedUnits: string[],
): { value: number; unit: string; allowed: boolean } {
  if (allowedUnits.includes(unit)) return { value, unit, allowed: true }
  const factors = ENERGY_FACTORS[unit] ? ENERGY_FACTORS : MASS_FACTORS[unit] ? MASS_FACTORS : null
  const target = factors ? allowedUnits.find(candidate => factors[candidate]) : undefined
  if (!factors || !target) return { value, unit, allowed: false }
  // 1200 mg → 1.2 g 这类换算会留下浮点噪声，收到 10 位有效数字
  return { value: Number((value * (factors[unit] / factors[target])).toPrecision(10)), unit: target, allowed: true }
}

/** 警告 → i18n 键与参数（文案在各端 locales / ARB 里） */
export function scanWarningMessage(warning: ScanWarning): { key: string; params: Record<string, unknown> } {
  switch (warning.code) {
    case 'value_unreadable':
      return { key: 'nutritionScan.warnValueUnreadable', params: { name: warning.name } }
    case 'unit_unknown':
      return { key: 'nutritionScan.warnUnitUnknown', params: { name: warning.name, unit: warning.unit } }
    case 'duplicate':
      return { key: 'nutritionScan.warnDuplicate', params: { name: warning.name } }
    case 'bound':
      return { key: 'nutritionScan.warnBound', params: { name: warning.name, bound: warning.bound, value: warning.value } }
    case 'unreadable':
      return { key: 'nutritionScan.warnUnreadable', params: { name: warning.name } }
    default:
      return { key: 'nutritionScan.warnBasisFallback', params: {} }
  }
}

// ---- 本地（离线）模式 ----

export const MAX_SCAN_IMAGE_BYTES = 6 * 1024 * 1024

/** 按文件头判断图片类型（与后端 detect_image_type 同规则）；不认识返回 null */
export function sniffImageType(bytes: Uint8Array): string | null {
  const at = (offset: number, signature: number[]) =>
    signature.every((byte, index) => bytes[offset + index] === byte)
  if (at(0, [0xff, 0xd8, 0xff])) return 'image/jpeg'
  if (at(0, [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) return 'image/png'
  if (at(0, [0x47, 0x49, 0x46, 0x38, 0x37, 0x61]) || at(0, [0x47, 0x49, 0x46, 0x38, 0x39, 0x61])) {
    return 'image/gif'
  }
  // RIFF....WEBP
  if (at(0, [0x52, 0x49, 0x46, 0x46]) && at(8, [0x57, 0x45, 0x42, 0x50])) return 'image/webp'
  return null
}

export interface LocalScanAi {
  provider: 'openai' | 'anthropic'
  apiKey: string
  model: string
  baseUrl?: string
  timeoutSeconds: number
}

/**
 * 本地模式的拍照识别用哪个浏览器可直连的 provider：场景 provider 优先，留空跟随餐食推荐；
 * 未启用 / 缺密钥 / 缺端点 / 只能服务端跑的 claude_code、codex → null（不可用）。
 */
export function resolveLocalScanAi(cfg: any): LocalScanAi | null {
  const scan = cfg?.nutrition_scan || {}
  if (scan.enabled === false) return null
  const provider = scan.provider || cfg?.meal_plan?.provider
  if (provider !== 'openai' && provider !== 'anthropic') return null
  const section = cfg?.ai?.providers?.[provider]
  if (!section?.enabled || !section.api_key || !section.base_url) return null
  return {
    provider,
    apiKey: section.api_key,
    model: section.model || (provider === 'anthropic' ? 'claude-sonnet-4-6' : 'gpt-4o-mini'),
    baseUrl: section.base_url,
    timeoutSeconds: Number(scan.timeout_seconds) || 90,
  }
}

export function bytesToBase64(bytes: Uint8Array): string {
  let binary = ''
  const chunk = 0x8000
  for (let i = 0; i < bytes.length; i += chunk) {
    binary += String.fromCharCode(...bytes.subarray(i, i + chunk))
  }
  return btoa(binary)
}
