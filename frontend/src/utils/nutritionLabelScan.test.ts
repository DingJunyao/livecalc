import assert from 'node:assert/strict'
import { test } from 'node:test'
import {
  bytesToBase64,
  canonicalNutrient,
  canonicalUnit,
  coerceNutrientUnit,
  extractJson,
  normalizeScan,
  resolveLocalScanAi,
  scanWarningMessage,
  sniffImageType,
} from './nutritionLabelScan.ts'

// ==================== 解析 ====================

test('extractJson：容忍代码块、前后多余文字、字符串里的花括号', () => {
  const raw = { basis: { amount: 100, unit: 'g' }, nutrients: [] }
  assert.deepEqual(extractJson(raw), raw)
  assert.deepEqual(extractJson('```json\n{"a": 1}\n```'), { a: 1 })
  assert.deepEqual(extractJson('结果如下：{"a": "x}y", "b": {"c": 1}} 完'), { a: 'x}y', b: { c: 1 } })
  assert.equal(extractJson('not json'), null)
  assert.equal(extractJson(null), null)
  assert.equal(extractJson('[1, 2]'), null)
})

test('normalizeScan：标准营养成分表（单位并写、限定符、千分位、括注）', () => {
  const result = normalizeScan({
    product_name: ' XX牌 味精 ',
    basis: { amount: 100, unit: 'g' },
    nutrients: [
      { name: '能量', value: 1822, unit: 'kJ' },
      { name: '蛋白质', value: '8.0g', unit: '' },
      { name: '饱和脂肪（酸）', value: '≤0.3', unit: 'g' },
      { name: '钠', value: '1,200', unit: 'mg' },
      { name: '牛磺酸', value: 50, unit: 'mg' },
      { name: '维生素A（视黄醇当量）', value: 120, unit: 'μg' },
    ],
    unreadable: [],
  })
  assert.deepEqual(result.basis, { amount: 100, unit: 'g' })
  assert.equal(result.product_name, 'XX牌 味精')
  assert.deepEqual(result.nutrients, [
    { key: 'energy', name: '能量', value: 1822, unit: 'kJ', raw_name: '能量' },
    { key: 'protein', name: '蛋白质', value: 8, unit: 'g', raw_name: '蛋白质' },
    { key: 'saturated_fat', name: '饱和脂肪', value: 0.3, unit: 'g', raw_name: '饱和脂肪（酸）' },
    { key: 'sodium', name: '钠', value: 1200, unit: 'mg', raw_name: '钠' },
    { key: null, name: '牛磺酸', value: 50, unit: 'mg', raw_name: '牛磺酸' },
    { key: 'vitamin_a_rae', name: '维生素A', value: 120, unit: 'μg', raw_name: '维生素A（视黄醇当量）' },
  ])
  // 限定符只提示、不拦
  assert.deepEqual(result.warnings, [{ code: 'bound', name: '饱和脂肪（酸）', bound: '≤', value: 0.3 }])
})

test('normalizeScan：看不清 / 单位不认识 / 重复 / 负数不录入并给出警告', () => {
  const result = normalizeScan({
    nutrients: [
      { name: '能量', value: 1822, unit: 'kJ' },
      { name: '铁', value: null, unit: 'mg' },
      { name: '钙', value: 80, unit: 'XX' },
      { name: '能量', value: 435, unit: 'kcal' },
      { name: '维生素C', value: -1, unit: 'mg' },
    ],
    unreadable: ['锌', { name: '硒' }],
  })
  assert.deepEqual(result.nutrients.map(n => n.key), ['energy'])
  assert.deepEqual(result.warnings, [
    { code: 'value_unreadable', name: '铁' },
    { code: 'unit_unknown', name: '钙', unit: 'XX' },
    { code: 'duplicate', name: '能量' },
    { code: 'value_unreadable', name: '维生素C' },
    { code: 'unreadable', name: '锌' },
    { code: 'unreadable', name: '硒' },
    { code: 'basis_fallback' },
  ])
})

test('normalizeScan：进口标签英文 + 罕见单位', () => {
  const result = normalizeScan({
    basis: { amount: 240, unit: 'mL' },
    nutrients: [
      { name: 'Calories', value: 110, unit: 'kcal' },
      { name: 'Total Fat', value: 2.5, unit: 'g' },
      { name: 'Saturated Fat', value: 1, unit: 'g' },
      { name: 'Total Sugars', value: 12, unit: 'g' },
      { name: 'Niacin', value: 2000, unit: '焦耳' },
      { name: '铁', value: 2, unit: 'mcg' },
    ],
  })
  assert.deepEqual(result.nutrients.map(n => n.key), ['energy', 'fat', 'saturated_fat', 'sugar', 'niacin', 'iron'])
  assert.equal(result.nutrients[4].unit, 'kJ')
  assert.ok(Math.abs(result.nutrients[4].value - 2) < 1e-9)
  assert.equal(result.nutrients[5].unit, 'μg')
  assert.deepEqual(result.basis, { amount: 240, unit: 'mL' })
})

test('normalizeScan：基准的几种写法与回落', () => {
  const nutrients = [{ name: '钠', value: 5, unit: 'mg' }]
  assert.deepEqual(normalizeScan({ nutrients }).basis, { amount: 100, unit: 'g' })
  assert.deepEqual(normalizeScan({ nutrients, basis: { amount: '100g', unit: '' } }).basis, { amount: 100, unit: 'g' })
  assert.deepEqual(normalizeScan({ nutrients, basis: '每份（30g）' }).basis, { amount: 30, unit: 'g' })
  assert.deepEqual(normalizeScan({ nutrients, basis: '每100mL' }).basis, { amount: 100, unit: 'mL' })
  // 非质量/体积单位、非正数 → 回落每 100 g 并提示
  const bag = normalizeScan({ nutrients, basis: { amount: 1, unit: '袋' } })
  assert.deepEqual(bag.basis, { amount: 100, unit: 'g' })
  assert.deepEqual(bag.warnings, [{ code: 'basis_fallback' }])
})

test('normalizeScan：最多 40 项', () => {
  const result = normalizeScan({
    nutrients: Array.from({ length: 60 }, (_, i) => ({ name: `自定义${i}`, value: 1, unit: 'g' })),
  })
  assert.equal(result.nutrients.length, 40)
})

test('canonicalNutrient：常见项目名归一到稳定 key', () => {
  const cases: Array<[string, string | null]> = [
    ['能量', 'energy'], ['Energy', 'energy'], ['热量', 'energy'], ['Calories', 'energy'],
    ['饱和脂肪（酸）', 'saturated_fat'], ['饱和脂肪酸', 'saturated_fat'], ['Saturated fat', 'saturated_fat'],
    ['反式脂肪（酸）', 'trans_fat'], ['碳水化合物', 'carbohydrate'],
    ['Total Carbohydrate', 'carbohydrate'], ['维生素A（视黄醇当量）', 'vitamin_a_rae'],
    ['叶酸（DFE）', 'folate'], ['烟酸', 'niacin'], ['膳食纤维', 'fiber'], ['牛磺酸', null], ['', null],
  ]
  for (const [name, key] of cases) {
    assert.equal(canonicalNutrient(name)?.key ?? null, key, name)
    if (key) assert.equal(canonicalNutrient(name)?.name, SCAN_NAMES[key])
  }
})

const SCAN_NAMES: Record<string, string> = {
  energy: '能量', saturated_fat: '饱和脂肪', trans_fat: '反式脂肪', carbohydrate: '碳水化合物',
  vitamin_a_rae: '维生素A', folate: '叶酸', niacin: '烟酸', fiber: '膳食纤维',
}

test('canonicalUnit：各种写法归一', () => {
  const cases: Array<[unknown, string | null]> = [
    ['kJ', 'kJ'], ['kj', 'kJ'], ['千焦', 'kJ'], ['大卡', 'kcal'], ['g', 'g'], ['克', 'g'],
    ['毫克', 'mg'], ['μg', 'μg'], ['µg', 'μg'], ['ug', 'μg'], ['mcg', 'μg'], ['IU', 'IU'],
    ['ml', 'mL'], ['L', 'L'], ['J', 'J'], ['焦耳', 'J'], ['XX', null], [null, null], ['', null],
  ]
  for (const [raw, expected] of cases) assert.equal(canonicalUnit(raw), expected, String(raw))
})

// ==================== 套进编辑器 ====================

test('coerceNutrientUnit：能折算就折到可选单位，折不了原样返回', () => {
  // 本来就在候选里：原样
  assert.deepEqual(coerceNutrientUnit(1822, 'kJ', ['kcal', 'kJ']), { value: 1822, unit: 'kJ', allowed: true })
  // 1200 mg → 1.2 g（不能带浮点噪声）
  const mg = coerceNutrientUnit(1200, 'mg', ['g'])
  assert.deepEqual(mg, { value: 1.2, unit: 'g', allowed: true })
  // 60 μg → 0.06 mg
  assert.deepEqual(coerceNutrientUnit(60, 'μg', ['mg', 'g']), { value: 0.06, unit: 'mg', allowed: true })
  // 能量只在标签单位不可选时才换算
  const kJ = coerceNutrientUnit(435, 'kcal', ['kJ'])
  assert.equal(kJ.unit, 'kJ')
  assert.equal(kJ.allowed, true)
  assert.ok(Math.abs(kJ.value - 1820.04) < 1e-6)
  // IU 折不到质量单位：原样返回，由调用方把单位补进候选
  assert.deepEqual(coerceNutrientUnit(300, 'IU', ['mg', 'g']), { value: 300, unit: 'IU', allowed: false })
})

test('scanWarningMessage：警告码 → i18n 键', () => {
  assert.deepEqual(scanWarningMessage({ code: 'value_unreadable', name: '铁' }), {
    key: 'nutritionScan.warnValueUnreadable', params: { name: '铁' },
  })
  assert.deepEqual(scanWarningMessage({ code: 'unit_unknown', name: '钙', unit: 'XX' }), {
    key: 'nutritionScan.warnUnitUnknown', params: { name: '钙', unit: 'XX' },
  })
  assert.deepEqual(scanWarningMessage({ code: 'basis_fallback' }), {
    key: 'nutritionScan.warnBasisFallback', params: {},
  })
})

// ==================== 本地模式 ====================

test('sniffImageType：按文件头判断，与后端同规则', () => {
  const bytes = (hex: string) => Uint8Array.from(hex.match(/.{2}/g)!.map(h => parseInt(h, 16)))
  assert.equal(sniffImageType(bytes('ffd8ffe0')), 'image/jpeg')
  assert.equal(sniffImageType(bytes('89504e470d0a1a0a')), 'image/png')
  assert.equal(sniffImageType(bytes('474946383761')), 'image/gif')
  assert.equal(sniffImageType(bytes('474946383961')), 'image/gif')
  assert.equal(sniffImageType(bytes('52494646000000005745425056503820')), 'image/webp')
  // RIFF 但不是 WEBP（WAVE）；空内容；文本
  assert.equal(sniffImageType(bytes('524946460000000057415645')), null)
  assert.equal(sniffImageType(new Uint8Array(0)), null)
  assert.equal(sniffImageType(new TextEncoder().encode('{"a":1}')), null)
})

test('resolveLocalScanAi：场景 provider 优先，留空跟随餐食推荐；不可直连/未配置返回 null', () => {
  const openai = { enabled: true, base_url: 'https://api.example.com/v1', api_key: 'sk-x', model: 'gpt-x' }
  const anthropic = { enabled: true, base_url: 'https://api.anthropic.com', api_key: 'sk-a', model: '' }
  const cfg = (extra: Record<string, unknown> = {}) => ({
    meal_plan: { provider: 'openai' },
    nutrition_scan: { enabled: true, provider: '', timeout_seconds: 33 },
    ai: { providers: { openai, anthropic } },
    ...extra,
  })
  // 跟随餐食推荐
  assert.deepEqual(resolveLocalScanAi(cfg()), {
    provider: 'openai', apiKey: 'sk-x', model: 'gpt-x', baseUrl: 'https://api.example.com/v1', timeoutSeconds: 33,
  })
  // 单独指定
  assert.equal(resolveLocalScanAi(cfg({ nutrition_scan: { provider: 'anthropic' } }))?.provider, 'anthropic')
  // 模型留空用默认
  assert.equal(resolveLocalScanAi(cfg({ nutrition_scan: { provider: 'anthropic' } }))?.model, 'claude-sonnet-4-6')
  assert.equal(resolveLocalScanAi(cfg({ nutrition_scan: { provider: 'anthropic', timeout_seconds: 0 } }))?.timeoutSeconds, 90)
  // 关闭 / 只能服务端跑的 provider / 未启用 / 缺密钥
  assert.equal(resolveLocalScanAi(cfg({ nutrition_scan: { enabled: false } })), null)
  assert.equal(resolveLocalScanAi(cfg({ meal_plan: { provider: 'claude_code' } })), null)
  assert.equal(resolveLocalScanAi(cfg({ ai: { providers: { openai: { ...openai, enabled: false } } } })), null)
  assert.equal(resolveLocalScanAi(cfg({ ai: { providers: { openai: { ...openai, api_key: '' } } } })), null)
  assert.equal(resolveLocalScanAi(null), null)
})

test('bytesToBase64：分块拼接与整体编码一致', () => {
  const bytes = Uint8Array.from({ length: 0x9000 }, (_, i) => (i * 7 + 3) % 256)
  assert.equal(bytesToBase64(bytes), Buffer.from(bytes).toString('base64'))
  assert.equal(bytesToBase64(new Uint8Array(0)), '')
})
