// Product spec groups — local mode (IndexedDB).
import { addOne, getAll, getById, putOne, deleteOne, getByIndex } from '../database'
import { localError } from '../../../utils/localErrors'

function memberCount(products: any[], groupId: number) {
  return products.filter(p => p.spec_group_id === groupId && p.is_active !== false).length
}

export async function listSpecGroups(_params: Record<string, string>, query?: any): Promise<any> {
  const ingredientId = query?.ingredient_id ? parseInt(query.ingredient_id) : null
  const search = String(query?.search || '').toLowerCase()
  const groups = (await getAll('product_spec_groups') as any[]).filter(g => g.is_active !== false)
  const products = await getAll('products') as any[]
  return groups
    .filter(g => !ingredientId || g.ingredient_id === ingredientId)
    .filter(g => !search || String(g.name || '').toLowerCase().includes(search))
    .map(g => ({
      ...g,
      member_count: memberCount(products, g.id),
      members: [],
    }))
}

export async function getSpecGroup(params: Record<string, string>): Promise<any> {
  const id = parseInt(params.groupId || params.id)
  const group = await getById('product_spec_groups', id)
  if (!group || group.is_active === false) throw localError('notFound', 404, { id })
  const products = (await getAll('products') as any[]).filter(p => p.spec_group_id === id && p.is_active !== false)
  return { ...group, member_count: products.length, members: products.map(p => ({ id: p.id, name: p.name, barcodes: p.barcode ? [p.barcode] : [] })) }
}

export async function createSpecGroup(_params: Record<string, string>, data?: any): Promise<any> {
  const id = await addOne('product_spec_groups', {
    name: String(data?.name || '').trim(),
    ingredient_id: data?.ingredient_id,
    custom_nutrition_data: null,
    custom_nutrition_source: null,
    is_active: true,
    created_at: new Date().toISOString(),
    updated_at: new Date().toISOString(),
  })
  if (data?.initial_product_id) {
    const product = await getById('products', data.initial_product_id)
    if (product) await putOne('products', { ...product, spec_group_id: id })
  }
  return await getById('product_spec_groups', id as number)
}

export async function updateSpecGroup(params: Record<string, string>, data?: any): Promise<any> {
  const id = parseInt(params.groupId || params.id)
  const group = await getById('product_spec_groups', id)
  if (!group) throw localError('notFound', 404, { id })
  await putOne('product_spec_groups', { ...group, ...(data || {}), id, updated_at: new Date().toISOString() })
  return await getById('product_spec_groups', id)
}

export async function deleteSpecGroup(params: Record<string, string>): Promise<any> {
  const id = parseInt(params.groupId || params.id)
  const products = (await getAll('products') as any[]).filter(p => p.spec_group_id === id && p.is_active !== false)
  if (products.length) throw localError('specGroupHasMembers', 400, { id })
  const group = await getById('product_spec_groups', id)
  if (group) await putOne('product_spec_groups', { ...group, is_active: false, updated_at: new Date().toISOString() })
  return { ok: true }
}

export async function getSpecGroupNutrition(params: Record<string, string>): Promise<any> {
  const id = parseInt(params.groupId || params.id)
  const group = await getById('product_spec_groups', id)
  if (!group) throw localError('notFound', 404, { id })
  const products = (await getAll('products') as any[]).filter(p => p.spec_group_id === id && p.is_active !== false)
  return {
    spec_group_id: id,
    spec_group_name: group.name,
    custom_nutrition_data: group.custom_nutrition_data ?? null,
    custom_nutrition_source: group.custom_nutrition_source ?? null,
    member_count: products.length,
  }
}

export async function updateSpecGroupNutrition(params: Record<string, string>, data?: any): Promise<any> {
  const id = parseInt(params.groupId || params.id)
  const group = await getById('product_spec_groups', id)
  if (!group) throw localError('notFound', 404, { id })
  const nutrition = data?.custom_nutrition_data ?? null
  await putOne('product_spec_groups', {
    ...group,
    custom_nutrition_data: nutrition,
    custom_nutrition_source: nutrition ? 'custom' : null,
    updated_at: new Date().toISOString(),
  })
  return { message: 'ok', custom_nutrition_data: nutrition }
}

export async function similarProducts(_params: Record<string, string>, query?: any): Promise<any> {
  const name = String(query?.name || '').trim().toLowerCase()
  const barcode = String(query?.barcode || '').trim()
  const ingredientId = query?.ingredient_id ? parseInt(query.ingredient_id) : null
  if (!name && !barcode && !ingredientId) return []
  const products = (await getAll('products') as any[]).filter(p => p.is_active !== false)
  const groups = await getAll('product_spec_groups') as any[]
  const groupById = new Map(groups.map(g => [g.id, g]))
  // 条码 = 旧的单条码字段 + 多条码表里的有效行（「追加条码」写在表里）
  const codesByProduct = new Map<number, string[]>()
  for (const row of (await getAll('product_barcodes') as any[])) {
    if (row.is_active === false) continue
    codesByProduct.set(row.product_id, [...(codesByProduct.get(row.product_id) || []), row.barcode])
  }
  return products
    .map(p => {
      const codes = [...(p.barcode ? [p.barcode] : []), ...(codesByProduct.get(p.id) || [])]
      let score = 0
      if (barcode && codes.includes(barcode)) score = 1
      else if (name && String(p.name || '').toLowerCase() === name) score = 0.98
      else if (name && String(p.name || '').toLowerCase().includes(name)) score = 0.8
      else if (ingredientId && p.ingredient_id === ingredientId) score = 0.3
      return { p, codes, score }
    })
    .filter(item => item.score > 0)
    .sort((a, b) => b.score - a.score)
    .slice(0, 8)
    .map(({ p, codes, score }) => ({
      id: p.id,
      name: p.name,
      ingredient_id: p.ingredient_id,
      ingredient_name: null,
      barcodes: codes,
      spec_group_id: p.spec_group_id ?? null,
      spec_group_name: p.spec_group_id ? (groupById.get(p.spec_group_id)?.name ?? null) : null,
      score,
      reasons: [],
      // 名下还没有该条码 → 可追加给它（与后端 append_barcode 同义）
      actions: barcode
        ? codes.includes(barcode)
          ? ['use_existing', 'open']
          : ['append_barcode', 'use_existing', 'open']
        : ['join_group', 'open'],
    }))
}
