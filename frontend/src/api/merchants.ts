import { api } from './client'

// 后端 GET /merchants 单页上限 100 且默认按创建时间倒序返回营业中商家；
// 只取一页会在商家较多时漏掉较早创建的店（记价下拉曾因此缺「苏果超市明发江湾新城店」）。
// 按 total 翻页取全，最多 10 页兜底防死循环。
export async function fetchAllMerchants(extraParams: Record<string, unknown> = {}): Promise<unknown[]> {
  const pageSize = 100
  const all: unknown[] = []
  let skip = 0
  for (let i = 0; i < 10; i++) {
    const res: any = await api.get('/merchants', { params: { skip, limit: pageSize, ...extraParams } })
    const items: unknown[] = res?.items || []
    all.push(...items)
    const total = typeof res?.total === 'number' ? res.total : null
    if (items.length < pageSize || (total !== null && all.length >= total)) break
    skip += pageSize
  }
  return all
}
