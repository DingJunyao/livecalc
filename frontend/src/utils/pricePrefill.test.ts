import assert from 'node:assert/strict'
import { test } from 'node:test'
import { parseSpecs, primarySpec, stripSpec, lastSpecSuffix } from './specParser.ts'
import { defaultRecordQuantity, massJinAnnotationValue, type UnitInfoIndex } from './pricePrefill.ts'

// ==================== 规格解析 ====================

test('parseSpecs 提取质量/体积/计数规格', () => {
  assert.deepEqual(parseSpecs('有机菠菜 300g'), [{ amount: 300, unit: 'g' }])
  assert.deepEqual(parseSpecs('纯牛奶 250ML'), [{ amount: 250, unit: 'mL' }])
  assert.deepEqual(parseSpecs('洗衣液 2L'), [{ amount: 2, unit: 'L' }])
  assert.deepEqual(parseSpecs('五花肉 1.5斤'), [{ amount: 1.5, unit: '斤' }])
  assert.deepEqual(parseSpecs('抽纸 3包'), [{ amount: 3, unit: '包' }])
  assert.deepEqual(parseSpecs('菠菜 300克'), [{ amount: 300, unit: 'g' }])
})

test('primarySpec 取最后一个匹配（规格惯例在尾部）', () => {
  assert.deepEqual(primarySpec('鸡蛋 10枚 500g'), { amount: 500, unit: 'g' })
  assert.equal(primarySpec('无规格商品'), null)
})

test('parseSpecs 忽略非食品规格单位', () => {
  assert.deepEqual(parseSpecs('维生素 500mg'), [])
  assert.deepEqual(parseSpecs(''), [])
  assert.deepEqual(parseSpecs(null), [])
})

test('stripSpec / lastSpecSuffix：变体命名基底与规格后缀', () => {
  assert.equal(stripSpec('菠菜 300g'), '菠菜')
  assert.equal(stripSpec('牛奶 250ml 1L箱'), '牛奶 箱')
  assert.equal(stripSpec('无规格商品'), '无规格商品')
  assert.equal(lastSpecSuffix('菠菜 300g'), '300g')
  assert.equal(lastSpecSuffix('鸡蛋 10枚 500g'), '500g')
  assert.equal(lastSpecSuffix('无规格商品'), '')
})

// ==================== 记价默认数量 ====================

function index(entries: Array<[string, string, number]>): UnitInfoIndex {
  const map: UnitInfoIndex = new Map()
  for (const [name, type, factor] of entries) {
    const info = { unitType: type, siFactor: factor }
    map.set(name, info)
  }
  return map
}

const IDX = index([
  ['斤', 'mass', 0.5],
  ['g', 'mass', 0.001],
  ['kg', 'mass', 1],
  ['两', 'mass', 0.05],
  ['mL', 'volume', 0.001],
  ['L', 'volume', 1],
  ['袋', 'count', null],
])

test('默认数量：规格优先（同名直取，异名按类型折算）', () => {
  assert.equal(
    defaultRecordQuantity({ spec: { amount: 300, unitName: 'g' }, currentUnit: 'g', prefUnitName: '斤', unitIndex: IDX }),
    300,
  )
  assert.equal(
    defaultRecordQuantity({ spec: { amount: 300, unitName: 'g' }, currentUnit: '斤', prefUnitName: '斤', unitIndex: IDX }),
    0.6,
  )
  assert.equal(
    defaultRecordQuantity({ spec: { amount: 0.5, unitName: '斤' }, currentUnit: 'g', prefUnitName: '斤', unitIndex: IDX }),
    250,
  )
})

test('默认数量：体积/质量不互通，回退偏好折算', () => {
  assert.equal(
    defaultRecordQuantity({ spec: { amount: 250, unitName: 'mL' }, currentUnit: 'g', prefUnitName: '斤', unitIndex: IDX }),
    500,
  )
})

test('默认数量：无规格时按 1 个记价偏好单位折算（斤→g=500，同单位=1）', () => {
  assert.equal(
    defaultRecordQuantity({ spec: null, currentUnit: 'g', prefUnitName: '斤', unitIndex: IDX }),
    500,
  )
  assert.equal(
    defaultRecordQuantity({ spec: null, currentUnit: '斤', prefUnitName: '斤', unitIndex: IDX }),
    1,
  )
  assert.equal(
    defaultRecordQuantity({ spec: null, currentUnit: '袋', prefUnitName: '斤', unitIndex: IDX }),
    1,
  )
})

test('默认数量：索引缺失时只有同名规格可用', () => {
  assert.equal(
    defaultRecordQuantity({ spec: { amount: 300, unitName: 'g' }, currentUnit: 'g', prefUnitName: '斤', unitIndex: null }),
    300,
  )
  assert.equal(
    defaultRecordQuantity({ spec: { amount: 300, unitName: 'g' }, currentUnit: '斤', prefUnitName: '斤', unitIndex: null }),
    1,
  )
})

// ==================== 质量数量按斤附注 ====================

test('massJinAnnotationValue：整半斤才附注', () => {
  assert.equal(massJinAnnotationValue(500, 'g'), '1')
  assert.equal(massJinAnnotationValue(250, 'g'), '0.5')
  assert.equal(massJinAnnotationValue(1, '斤'), '1')
  assert.equal(massJinAnnotationValue(1.5, '斤'), '1.5')
  assert.equal(massJinAnnotationValue(1, 'kg'), '2')
  assert.equal(massJinAnnotationValue(5, '100g'), '1')
  assert.equal(massJinAnnotationValue(10, '两'), '1')
})

test('massJinAnnotationValue：400g 等非整半斤不附注', () => {
  assert.equal(massJinAnnotationValue(400, 'g'), null)
  assert.equal(massJinAnnotationValue(800, 'g'), null)
  assert.equal(massJinAnnotationValue(200, 'g'), null)
})

test('massJinAnnotationValue：非质量单位/非法值不附注', () => {
  assert.equal(massJinAnnotationValue(500, 'mL'), null)
  assert.equal(massJinAnnotationValue(3, '袋'), null)
  assert.equal(massJinAnnotationValue(0, 'g'), null)
  assert.equal(massJinAnnotationValue(null, 'g'), null)
  assert.equal(massJinAnnotationValue('abc', 'g'), null)
})
