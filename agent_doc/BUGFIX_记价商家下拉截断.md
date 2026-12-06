# BUGFIX: 记价新增/编辑页商家下拉截断（老店消失）

日期：2026-12-06
端：移动端（主）+ Web（隐患）
关联：[BUGFIX_快速填写商家下拉截断.md](BUGFIX_快速填写商家下拉截断.md)（同源问题的上一轮修复，只覆盖了快速填写页）

## 现象

新增价格记录（移动端整页表单）的商家下拉里没有「苏果超市明发江湾新城店」「美道家梦之城店」。本地库验证：两家店数据正常（未关闭、`is_open=1`），分别按 `created_at` 倒序排第 **21**、**28** 名——营业商家共 28 家，第 21 名之后全部不在下拉里（万客隆鲸选、大润发浦口店、千禧三分店、三门峡供水集团、美道家万达广场店、丹尼斯同批被截断，用户只报了想用的两家）。

## 根因

- 后端 `GET /merchants` 按 `created_at desc` 分页返回，单页上限 100。
- 移动端记价新增页（`price_record_form_screen.dart`）读的是共享的 `merchantListProvider`，其 `load()` 只拉第一页（`merchantPageSize = 20`），`loadMore` 只有商家列表页的滚动会触发；表单页只调一次 `load()` 且从不翻页 → 下拉只有最新 20 家。
- 编辑价格记录页（`price_record_edit_screen.dart`）的商家候选由调用方传入，三个调用方（价格列表 / 商品详情 / 原料详情）同样传 `merchantListProvider.items`（只有第一页）→ 同样截断。价格列表保存后的「商家名反查」也用同一份第一页列表，老商家会显示成「未知商家」。
- Web 端 `PriceRecordForm.vue` / `PricesView.vue` / `QuickPriceRecordDialog.vue` 单页 `limit: 100`：本地 28 家不会触发，商家数超 100 后在生产复现同类截断（上一轮「快速填写」修复未覆盖这三处）。

## 修复

### 移动端

- `MerchantRepository` 新增 `fetchAll({includeClosed})`：按 `total` 翻页取全（单页 100，最多 10 页兜底）。
- 记价新增页改用本地 `_merchants` 全量列表 + 可注入 `merchantRepository`（测试缝），不再依赖共享 `merchantListProvider`（顺带消除表单页 `load()` 污染列表页分页状态的副作用）；会话记忆商家名回填 / 币种同步在取全完成后执行。
- `price_record_edit_screen.dart` 新增共享入口 `loadEditScreenMerchants()`：内部走 `fetchAll()`，失败返回空列表不阻塞打开编辑页；三个调用方与价格列表保存后的商家名反查统一改用它取全的列表。

### Web

- 新增 `src/api/merchants.ts` 的 `fetchAllMerchants()`（按 total 翻页取全，与 QuickFillView 原实现同逻辑）。
- `PriceRecordForm.vue` / `PricesView.vue` / `QuickPriceRecordDialog.vue` 三处 `limit: 100` 单页改为 `fetchAllMerchants()`；`QuickFillView.vue` 的内联翻页循环同步收敛到共享 helper（逻辑不变）。

## 验证

- 移动端：`price_record_form_screen_test.dart` 新增「商家翻页取全：首页放满 100 家时第 101 位的店也在下拉里」（`_PagedMerchantRepository` 首页 100 条 + 第 101 位老店，断言翻页取全、选中保存带对 merchantId、只发两页请求）；表单测试改经 `merchantRepository` 注入 fake（不再 override provider）。`price_list_screen_test.dart` 新增 `_EditMerchantsApiAdapter`（本地 dio adapter 应答 `/merchants`，与 localized_prices_test 同模式）。merchants + prices 全量测试通过（仅 3 例 apple_map 既有基线失败）；`flutter analyze` 0 error/warning（存量 deprecation info 不变）。
- Web：`npm run build` ✓；无新增 i18n key。
- 排查方法备忘：先查库确认数据在不在（`is_open`/软删/地区），再对 `GET /merchants` 的排序+分页按名次复算「为什么恰好是这两家不在」——第 21/28 名正好落在第一页之外，一眼定位截断。

## 边界

- 快速填写页（移动端 `quick_fill_screen.dart` 的 `_fetchAllMerchants` 返回 raw map、测试缝按 map 注入）未改为 Merchant 类型，避免牵动其测试；逻辑与 `fetchAll` 等价，留待后续收敛。
- 地区过滤（`include_other_regions` 默认 false，按用户计算范围过滤）是另一条独立机制：本例中两家店是被「页大小截断」隐藏的，不是被地区过滤隐藏的（地区过滤会按地区成组隐藏）。
