# 相似商品「追加条码」流程结束 + 规格组自定义命名（移动端 + Web + 后端）

日期：2026-12-11　｜　端：mobile + web + backend　｜　分支：master

## 现象（用户报障）

1. 新增商品时，相似商品里发现同一商品（只是条码不同，扫码没匹配上），点「追加条码」后**还留在新增页**——应该认为就是给旧商品加条码，流程应当结束；如果来自计价页，应回填旧商品。
2. 相似商品里点「加入规格组」且对方还没有组时，**静默用对方商品名建组**，没有机会自定义名称。

## 根因

### 问题一：追加条码不结束流程

- 移动端 `_appendBarcodeToSuggestion`（`product_form_screen.dart`）成功后只弹 SnackBar：不 pop、不返回 `ProductFormResult`。调用方（`price_record_form_screen` 的 `push<ProductFormResult>('/products/new')` + `_selectProduct(saved!.product!)`）本来就会用返回的旧商品回填，只差表单退出。
- Web 端 `append_barcode` 是**死代码**：`ProductsView.onSimilarAction` 写了处理分支，但后端 `product_similarity.py` 从不发该动作，`SimilarProductsPanel.actionLabel` 也没有标签 → web 用户根本无处点。
- Web 端 `use_existing`（直接使用）只关对话框跳商品详情，**不认 `returnTo`**——从计价页跳来的流程不会回填。

### 问题二：建组不问名称

- 移动端 `_applyJoinGroup` 与 web `onSimilarAction('join_group')` 都是直接 `createSpecGroup(name: item['name'])`。后端 `POST /product-spec-groups` 本来就接受自定义 name（非空即采用，为空才回退到初始商品名；同原料重名报「同原料下已存在同名规格组」）→ **后端无需改**，纯前端补输入环节。

## 修复

### 后端（`app/services/product_similarity.py`）

- 带 `barcode` 参数查相似且该商品名下没有该条码时，`actions` 头部插入 `append_barcode`（条码已属于该商品仍是 `use_existing`；不带条码查询不受影响）。新增回归测试 `test_similar_products_offers_append_barcode_for_unowned_code`。

### 移动端（`product_form_screen.dart`）

- `_pendingBarcodes()`：新增态 = 全部已添加条码 + 输入框未提交文本；编辑态只算新加的（原有条码再追加给别的商品只会撞「条码已存在」）。
- `_appendBarcodeToSuggestion`：批量追加所有待归属条码 → 成功后**新增态** `Navigator.pop(ProductFormResult(saved: true, product: getProduct(targetId)))`（读取失败退回相似行基本字段），调用方自动回填；**编辑态**只把已追加条码从当前表单移走并留在本页（不丢未保存修改），再次点「查看」才会离开。
- 失败处理：部分条码已追加成功时把它们从表单移走（重试只补剩下的）；错误文案改用 `_serverErrorDetail`（能透出「条码已存在」），不再错用「合并失败」。
- 「追加条码」按钮改为 `_pendingBarcodes().isNotEmpty` 驱动，条码输入框补 `onChanged: setState`（否则手输条码后按钮不刷新——widget 配置在上一次 build 已定型，`ListView` materialize 的还是旧树）。
- 建组改走 `_SpecGroupNameDialog`（独立 StatefulWidget，controller 在自身 dispose 释放——不能在 showDialog 返回后立刻 dispose，pop 退场动画期间 TextField 还在重建）：预填对方商品名可改；重名等错误留在框内（`_serverErrorDetail`），改名可直接重试；取消不建组。
- **顺带修掉既有崩溃**：`_applyJoinGroup` 先 `setState(_specGroupId=新组)` 再 `_loadSpecGroups()`，中间那一帧下拉 value 不在 items 里 → `DropdownButtonFormField` 断言爆炸（真实后端建组同样触发）。修法：同帧把新组就地补进 `_specGroups`。
- 顺带修 `ingredient_detail_screen`：`push<bool>` 改 `push<ProductFormResult>`（go_router 的 `push<T>` 用 `Completer<T?>` 完成结果，类型不匹配该调用方刷新分支永远走不到）。

### Web（`ProductsView.vue` / `SimilarProductsPanel.vue`）

- 面板 `actionLabel` 补 `append_barcode`（新 key `products.similarAppendBarcode` 三语）。
- `use_existing` / `append_barcode` 成功后统一走 `finishWithExistingProduct(product)`：有 `returnTo`（来自计价/快速填写）→ 写 `barcode-price-return` 并跳回（`PricesView.consumeReturnedProduct` / `QuickFillView.consumeProductReturn` 既有通道自动回填）；无 `returnTo` → 打开该商品详情。
- `append_barcode`：批量追加表单全部条码（部分失败把已成功的从表单移走）；`join_group` 建组前弹名称对话框（预填对方名、错误留框内可重试，新 key `products.specGroupCreateForHint`）。
- 本地模式（`api/local/handlers/specGroups.ts similarProducts`）：条码改为单条码字段 + `product_barcodes` 表有效行合集；名下没有该条码时 `actions` 补 `append_barcode`（与后端同义）。

## 验证

- 后端：`test_product_barcodes_spec_groups.py` 全过（含新 similar actions 用例）；compileall ✓。
- 移动端：`product_form_screen_test` 新增 3 例（新增态追加→退出+带回旧商品 / 建组对话框自定义名 / 编辑态追加→留页+条码移出），28/28 过；analyze 0 error/warning。
- Web：build ✓、check:i18n ✓。

## 经验

- **测试里 `ListView(children:)` 的子项滚进视口附近才 materialize**：表单底部的相似商品区块不滚到位 `find.text()` 就找不到（探针实测 build 已 similar=1 但文本不在树里）——先 `drag(ListView, Offset(0, -2400))` 再 ensureVisible。
- **flutter_test 里 `pumpAndSettle` 超时先怀疑加载圈**：探针的 fake 少 override 一个加载方法（如 `getMyWeight`），编辑态永远转圈 → CircularProgressIndicator 无限动画。复刻真实测试的 fake 要全。
- **fake 仓库记录入参时要连 `id` 一起记**：`listSpecGroups` 返回无 id 行会让下拉出现两个 null 项，直接撞 DropdownButton 断言，与生产 bug 症状相同但根因不同。
- 测试基线漂移：2026-12-11 全量基线 **14 例**（详见记忆）。
