# FEATURE：多条码 + 商品规格组 + 相似商品提示 + 删除品牌

> 2026-12-01。商品库从「一个商品一个条码、规格各自维护」改为：
> `product_barcodes` 一条商品多条码；「商品规格组」共享营养成分表；录入时提示相似商品；
> 品牌字段从系统移除（数据留在名称里，物理列暂保留作兼容）。

## 结论 / 用户决策

- 轻量规格组：组内共享营养；价格记录、条码、包装单位仍按商品独立，不做完整 SPU 重构。
- 新增条码与新增商品同权限（登录用户直接生效）；修改/删除条码普通用户走审核。
- 品牌直接删除：商品名称里已含品牌（352 个有品牌商品中 345 个名称已含品牌，6 个折叠进名称）。
- 规格组不是包装换算：`1 提 = 5 包` 仍由 `entity_quantity_links` 负责。

## 后端

- `ProductBarcode` 加 `uq_product_barcodes_barcode`；所有写操作走
  `services/product_barcode_service.py`（全局唯一、软删行复活改绑、主条码维护、合并迁移）。
- 商品 API：
  - 创建接受 `barcodes` / `barcode`（兼容主条码）；
  - 列表/详情返回 `barcodes` 列表与 `barcode`（主条码，兼容旧客户端）；
  - `POST /products/entity/{id}/barcodes` 登录用户直接新增；`PUT/DELETE` 普通用户提交
    `product_barcode` 提议（执行器 `executors/product_barcode.py`）。
- 规格组：`product_spec_groups` + `products.spec_group_id`；
  新增时可直接选一件已有商品作为首个规格（自动带名称/原料，并把该商品营养搬入组）；
  入组时在 `products.pre_group_custom_nutrition_*` 保存商品自身营养快照；
  解散组时按“保留自身 > 恢复快照 > 派发组营养”处理成员，不再要求先移空成员；
  `GET /product-spec-groups/{id}/value-comparison` 按成员最新价折算每 kg/L 并标出最划算规格。
  `GET/POST /product-spec-groups`、`GET/PUT/DELETE /{id}`、
  `GET/PUT /{id}/nutrition`。组名按同原料活跃组应用层唯一。
- 营养解析统一走 `services/product_nutrition_resolver.py`：
  商品独立营养 > 规格组共享营养 > 原料回退。加入空组时把商品营养搬进组并清空覆盖；
  组已有营养时保留商品独立覆盖。
- 相似商品：`services/product_similarity.py` + `GET /products/similar`
  （条码精确、去规格串同名、别名、SequenceMatcher，同原料加权）。
  「加入规格组」会把建议商品和当前商品一起入组：建议商品已有组则直接复用；
  没有组则以建议商品为初始成员建组，当前商品保存时再加入。
- 合并增强：价格记录、**条码**、别名/标签并集、营养/规格组、收藏、我的权重、商家常用顺序
  全部迁移并可回滚（`executors/product_merge.py`）。
- 品牌：API/Schema/扫码本地 payload/导出不再输出；旧导入包把品牌并进名称后忽略。
  物理列 `products.brand` 暂保留，后续与 `products.barcode` 一起清理。

## 数据迁移

- `alembic/versions/20261201_0001_multi_barcode_spec_groups.py`：
  建规格组表、加 `spec_group_id`、回填 `products.barcode`、去重后建唯一索引。
  幂等（inspector 判断），不假设 `20260314_0001` 是否执行过。
- `alembic/versions/20261201_0002_fold_brand_into_name.py`：
  仅当品牌完全不出现在名称中时折叠，并同步 `product_records.product_name` 快照。
- 三引擎 SQL：
  `backend/scripts/sql/20261201_multi_barcode_spec_group_{sqlite,mysql,postgresql}.sql`
  和 `20261201_fold_brand_{sqlite,mysql,postgresql}.sql`。
- 已在开发库副本上验证：stamp 到 `20261112_0001` 后 upgrade 两次均成功。

## Web

- `ProductBarcodesEditor.vue`（多条码 chips + 扫码添加）、`SimilarProductsPanel.vue`
  （加入规格组/合并/追加条码/打开）。
- `ProductsView` 新增商品支持多条码、规格组、相似提示；移除品牌字段与品牌筛选。
- `ProductDetail` 展示多条码与规格组，编辑时按差异增删条码；移除品牌。
- `IngredientDetail` 商品表单、`PricesView`/`QuickFillView` 建商品入口移除品牌（扫码品牌并入名称）。
- 本地模式 IndexedDB v7：`product_spec_groups` store、`product_barcodes.by_barcode`；
  本地 handler `specGroups.ts`、商品/营养/mealPlans 接规格组。

## 移动端

- `Product` 增加 `barcodes` / `specGroupId` / `specGroupName`；品牌字段保留但不再由后端返回。
- 商品表单：多条码 chips（扫码/回车添加）、移除品牌输入；扫码命中已有商品不再中断，提示直接使用。
- 商品详情展示规格组与多条码；列表移除品牌筛选与品牌副标题。
- `flutter analyze` 0 error/0 warning。

## 已知边界

- `products.barcode` / `products.brand` 物理列暂保留为兼容列，逻辑上已不再使用，后续版本清理。
- 移动端已接入规格组选择、相似商品面板（加入规格组/追加条码/合并/打开）、组共享营养编辑，
  以及商品列表右上角的「商品规格组」管理页（从商品新建/成员/共享营养/比价/解散）。
- Web 规格组管理页同样支持从已有商品创建（自动带名称/原料/营养）、解散、组内每 kg/L 比价。
- 导出包已增加 `product_spec_groups.json`，导入时先建组再按名称/旧 id 映射商品。

## 验证

- 后端：`tests/test_product_barcodes_spec_groups.py`（多条码/重复/复活/规格组营养/相似）。
- Web：`npm run build`、`npm run check:i18n` 通过。
- 移动端：`flutter analyze` 通过，`flutter gen-l10n` 已重新生成。
- 迁移脚本在开发库副本上验证幂等。
