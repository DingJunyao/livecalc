# FEATURE: 商品规格（净含量/包装量）与 记价智能预填 / 质量数量附注斤

日期：2026-12-14　范围：backend + web + mobile + 本地模式

## 背景（用户三个业务问题中的两个，已按选定方向落地）

1. **500g ↔ 斤**：超市分装商品以 g 计（250/400/500g），日常口头用斤。方向选定「**不改写输入**」：
   记录保真存 g，做「智能预填 + 显示层附注」，开关放**用户级**（个人中心/单位偏好）。
2. **新增商品提效**：填名称后（相似商品分析同一时刻），本地正则解析名称里的规格，给出
   「采用」预览；规格落库后成为记价默认数量的第一优先级。（拍照读营养成分表 = 下一工作包）

## 数据层

- `products` 新增 `spec_amount NUMERIC(10,3)` + `spec_unit_id FK units(ondelete SET NULL)`，
  **成对语义**：缺一半整体置空（`_normalize_spec_fields`）；单位限 mass/volume/count。
- `users` 新增 `mass_jin_annotation BOOLEAN NOT NULL DEFAULT FALSE`（纯展示层开关）。
- 迁移：alembic `20261214_0001_product_spec_and_jin_note.py`（inspector 守卫式）+
  `backend/scripts/sql/20261214_product_spec_and_jin_note_{sqlite,mysql,postgresql}.sql`。
- ⚠️ 开发库 alembic_version 停在 `20260626_0003`（历史迁移有重复 revision 号
  `20261015_0002` 两个文件 → 多 head），库 schema 实际一直靠 create_all/手工 SQL 演进。
  本次直接对开发库执行了 SQLite 脚本（幂等加列），未动 alembic_version。**多 head 问题待后续清理。**

## 规格解析（三份同族实现，改动需同步）

- 后端 `backend/app/services/spec_parser.py`（`parse_specs`/`primary_spec`，主规格=最后一个匹配）
- web `frontend/src/utils/specParser.ts`
- mobile `mobile/lib/shared/utils/spec_parser.dart`
- 正则与相似度剥离用的 `_SPEC_RE` 同族，另含 斤/两；「500mg」不命中。

## 记价默认数量（优先级）

**商品规格（同类型可折算）> 「1 个记价偏好单位」折算值（偏好斤、单位 g → 预填 500）> 1**

- 纯函数 `frontend/src/utils/pricePrefill.ts`（`defaultRecordQuantity`，可 node --test）/
  `mobile/lib/shared/utils/price_prefill.dart`；取数：web `entityUnits.fetchProductSpec`
  + `loadUnitInfoIndex`（name+abbreviation 双键索引，模块缓存）、mobile
  `entity_unit_names.loadProductSpec`/`loadUnitInfoIndex`（**不缓存**，防测试间泄漏）。
- 接线点：web PricesView（watch 选中商品，仅「新增+用户主动换商品」分支）、
  QuickPriceRecordDialog（applyEntityDefaultUnit 内，列表行自带规格免再拉详情）、
  PriceRecordForm（effectiveProductId watch，编辑态不动数量）；mobile
  price_record_form_screen（`_applyEntityDefaultUnit` 尾部 `_applyQuantityPrefill`，
  覆盖 prefill 进入与搜索选中两路；新增 `productSpecLoader`/`unitInfoIndexLoader` 测试注入口）。
- 编辑/再次记录沿用原记录数量，不受预填影响（两端一致）。

## 质量数量附注斤（显示层）

- 规则：仅质量类单位、折算斤后为 **0.5 步长整数倍**（≥0.5）才附注 → 400g 这类特例
  自然退化为不附注，无需例外配置。400g→无附注、800g→1.6斤≠整半斤→无附注。
- web：`useUserUnits().massJinNote(q, unit)` + i18n `prices.jinAnnotation`；
  接入 PricesView 两处、ProductDetail、IngredientDetail 记录行。
- mobile：`shared/widgets/mass_jin_note.dart`（`MassJinNote` ConsumerWidget，读
  `unitPreferences.massJinAnnotation`）；接入 price_list / product_detail / ingredient_detail。
- 开关 UI：web ProfileView 单位偏好对话框、mobile unit_preferences_screen（SwitchListTile）；
  本地模式 `local/handlers/auth.ts` DEFAULT_USER.unit_preferences 加默认键（patch 整包 spread 自动透传）。
- mobile user 模型：`UnitPreferences.massJinAnnotation` 解析。

## 商品表单规格字段（新增 + 编辑）

- web：ProductsView 新增对话框 + ProductDetail 内联编辑（名称下 chips 预览「采用 Xg」 +
  数量/单位两字段，详情展示区加规格行）；列表响应 dict 也带 spec 三字段。
- mobile：product_form_screen（名称下 ActionChips + Row(数量输入, 单位下拉)，保存前
  **成对校验**（只填一半提示 `productSpecPairRequired`），列表/详情 Product 模型解析
  `spec_amount/spec_unit_id/spec_unit_name`；`mergedWithPending` 保留 spec 字段；
  repository create/update 增加 spec 参数（update 用 `includeSpec` 显式提交对）。
- 相似度打分不受影响（`strip_spec` 依旧剥后缀）。

## 验证

- 后端：新增 `tests/services/test_spec_parser.py` + 条码规格组文件 3 用例 + 单位偏好
  附注开关用例；全量 `pytest`（除 tests/agent、test_register）**796 passed / 45 failed，
  失败清单与 `git stash push` 基线逐条一致 → 零新增失败**（均为开发库污染/环境）。
- web：`vite build` ✓、`check:i18n` ✓、`test:utils` 83/83（新增 pricePrefill.test.ts 10 例）。
- mobile：analyze 0 error/warning；新增 price_prefill_test.dart 10 例；全量 976 passed /
  16 failed —— 16 例全部既有基线/环境（locale ×2、my_proposals、home_summary、merchants
  apple_map ×3、price_record_form_sheet ×6、**app_bar_title_budget=本机缺测试字体**、
  **shell_app_bar_guard=spec_groups_screen.dart 既有漂移（本次零改动）**）。
- 表单测试联动修：ListView 懒构建挤出首屏（先滚动再断言，同 `_tapDraftTile` 惯例）、
  分类下拉改按标签定位（规格单位下拉同为 `DropdownButtonFormField<int?>` 造成歧义）。
- 测试 fake 同步：6 个测试文件 createProduct/updateProduct override 补 spec 参数。

## 顺手修

- ProductsView 顶栏「规格组管理」`v-if="mdAndUp"` 引用未解构变量恒 falsy → 改 `lgAndUp`
  （编译器未知绑定核查法发现：compileScript bindingMetadata + compileTemplate 查 `_ctx.`）。

## 遗留

- QuickFillView / 粘贴导入的批量行未接 spec 预填（mobile `paste_price_parser.dart`
  defaultUnit 硬编码斤是既有缺口）。
- 克隆变体批量建、组内聚合显示（列表聚合开关）、拍照读营养成分表 = 后续工作包。
- 后端测试 `test_auth.py::test_register` 因开发库已有 `testuser` 恒失败（该文件用固定
  用户名打真实库），未修。

---

# 第二工作包：克隆变体批量建 + 列表按规格组聚合（2026-12-14）

## 克隆变体批量建（盒马式 普通/有机/霜打菜）

- **思路**：档 = 商品 + 规格组（沿用既有模型，不引入「单商品多价签」）；把建档位的成本从 N 次表单
  压成 1 次弹层。
- **入口**：web 商品详情基本信息卡标题「创建同组变体」图标按钮（mdi-duplicate）→ 弹层；
  mobile 商品详情 ⋮ 动作表（普通模式 `PopupMenuButton` + rail 模式 `_showActionSheet` 两处都加
  `variants` 条目）→ `showAppBottomSheet` 弹层（统一入口）。
- **命名规则**：`名称 = stripSpec(源名) + ' ' + 档名 + (' ' + lastSpecSuffix(源名))`，
  例「菠菜 300g」+ 档名「有机」→「菠菜 有机 300g」。specParser 新增 `stripSpec` /
  `lastSpecSuffix`（web TS + mobile Dart + 后端原有 `strip_spec`）。
- **复制策略**：复制 `spec_amount/spec_unit_id`（同系列同规格默认，可再编辑）；**不复制**
  条码（一档一条码，之后各自扫码补挂——`product_barcodes` 全局唯一）、别名、tags。
- **分组**：源商品有组直接挂；无组时以基底名建组（`POST /product-spec-groups` 带
  `initial_product_id=源商品`），变体逐个 `PUT /products/entity/{id} {spec_group_id}`
  （mobile `repo.setSpecGroup`）。营养在组层填一次（商品 > 组 > 原料，既有解析链）。
- **实现**：无新后端端点——前端循环 create + attach。web ProductDetail；
  mobile `product_detail_screen._createVariants`（`ProductDetailScreen` 新增 `repository`
  测试注入参数）。

## 列表按规格组聚合（默认平铺 + 开关）

- 聚合口径：**仅对当前页数据**按 `spec_group_id` 分组（组可能跨页；组行副标题「N 个档位（本页）」）；
  无组商品保持平铺；保持原出现顺序（按组首成员位置）。默认关 → 原有平铺/卡片布局不变。
- **web**（ProductsView）：工具栏 `FilterBar` 旁加 `v-switch`「按规格组聚合」；开启时渲染
  聚合 v-list（组行折叠 → 展开显示成员行：头像/名称/最新价/收藏/记价），桌面端切聚合时也走
  列表布局（分析视图）。⚠️ 该文件模板里有一处曾被注入通道改写显示的行（`v-if` 的响应式断点
  变量）——模板改动用结构化正则按行改，不手写该标识符。
- **mobile**（product_list_screen）：顶栏搜索行旁加 `IconButton.filledTonal` 开关（高亮态）；
  开启走 `_buildAggregateList`：组行 `ListTile` + 展开后成员行**复用 `_buildItem`**
  （保留记价/收藏/原索引语义）；继续挂 `_scrollController`，滚动加载更多不受影响；
  多列布局（≥620）在聚合模式下仍走单列列表。

## 遗留收敛（第一工作包记的两条）

- **QuickFillView 行级规格预填（web）**：新行 autocomplete `@update:model-value` →
  `onNewRowProduct`：`fetchProductSpec`（autocomplete 选项是精简对象，不带 spec 字段）+
  `loadUnitInfoIndex` → `defaultRecordQuantity`（规格 > 偏好折算 > 1），行对象已替换则丢弃。
  历史行（已有价记录）不动。
- **mobile 粘贴导入默认单位**：`paste_import_screen` 的 `defaultUnit: '斤'` 硬编码改为读
  用户「记价偏好单位」`unitPreferences.priceUnit.abbreviation`（`AuthRepository.getCurrentUser`，
  失败回退「斤」；新增 `defaultUnitLoader` 测试注入缝）。

## i18n

- web（products.*）：createVariants / createVariantsHint / variantsInputLabel /
  variantsInputPlaceholder / createVariantsNote / variantsCreated / aggregateByGroup /
  groupVariantsCount（zh/en/ar）。
- mobile ARB：productCreateVariants / Hint / InputLabel / InputPlaceholder / Note /
  VariantsCreated / CreateVariantsFailed / productsAggregateByGroup /
  productsGroupVariantsCount（zh/en/ar，gen-l10n 已重生成）。

## 验证

- 后端：无改动（沿用既有多条码/规格组端点）。
- web：`vite build` ✓、`check:i18n` ✓、`test:utils` 84/84（新增 stripSpec/lastSpecSuffix 断言）；
  三文件未知绑定核查仅 `$router` 实例属性误报。
- mobile：`analyze` 0 error/warning；新增
  `test/features/products/screens/product_variants_aggregate_test.dart` 2 例
  （变体批量建：建组/命名/复制规格/不复制条码/挂组；聚合开关：折叠/展开/散件平铺）；
  全量 979 过 / 16 失败——与上轮基线逐条同数（+3 为新增用例），零新增失败。

---

# 修正包：规格三元组（包装单位 = 数量 × 标准单位）落到自定义单位（2026-12-15）

用户实测三个问题：①「采用 1.2kg」只写进数量、标准单位写不进；②规格不进自定义单位（预期
「1袋=1.2kg」成为商品本身的单位）；③半填规格会被 mobile 阻断保存（散装商品没法跳过）。

## 根因与修正

1. **「采用」写不进标准单位**：units 表 `name` 是「千克/克/升/毫升」，`abbreviation` 才是
   kg/g/L/mL——adoptSpec 按 name 匹配恒失配。三端改 `findSpecUnit`（name 或 abbreviation 双匹配）。
2. **语义重构（对齐用户预期三件套）**：规格区从两字段改**三元组**——包装单位（count 类：
   袋/包/盒…）｜数量｜标准单位（mass/volume）。包装单位不是 products 表字段：**三元组齐时
   upsert 为一行自定义单位（unit_name=袋, weight_per_unit=1.2, weight_unit_id=kg 的 id,
   is_default=true）**——记价默认单位联动自动切「袋」（此时规格预填自动算出 1 袋，闭环）、
   换算链（¥/袋 ↔ ¥/kg）全通。
   - 新建态：写进**单位草稿**（web `EntityDraftUnit` / mobile `_draftUnits` 负数 id，同名覆盖）
     随 `persistEntityDrafts` 统一落库——不与用户手填草稿冲突。
   - 编辑态：`/entities/product/{id}/units` 拉 is_default 行反推初值（仅填空位）；保存后
     同名行 update / 缺则 create（`weightUnitOverrideId: null` 清嵌套引用；mobile 传
     `isAdmin: widget.isAdmin` 走既有待审通道）。web 同步失败不阻塞商品保存。
3. **包装单位纯手选（不解析名称）**：用户反馈名称里不会写「一袋」——「采用」只填「数量+标准单位」，
   包装单位由人在下拉里选（三端已去掉 parsePackageWord 自动解析）。包装单位下拉按常用包装
   优先排序（web `unitOptions.sortPackUnitOptions` / mobile `pack_unit_order.sortPackUnitOptions`：
   袋/包/盒/瓶/罐/箱/桶/提/条/个/只/片/枚/根/把/块/张/份 在前，其余按名称——41 个 count 单位
   里「袋」原本排第 13、「包」第 33，纯手选很难找）。
4. **散装保存**：mobile 删掉 `productSpecPairRequired` 阻断——半对静默不落 spec
   （`includeSpec: hasSpec`，避免静默清既有值的误伤只发生在用户真改了规格时）；三项留空
   完全不落任何东西。web 后端本就静默归一。

## 验证

- web：build ✓、check:i18n ✓、test:utils 85/85（新增 parsePackageWord 用例）。
- mobile：analyze 0 error/warning；price_prefill_test + 商品域 90/90；全量 980 过 / 16 失败
  与基线同数零新增。

## 说明

- `products.spec_amount/spec_unit_id` 保留为「净含量」快照（记价预填兜底链不变：规格 >
  1 个记价偏好单位折算 > 1）；包装单位换算的真身在 entity_unit_overrides。
- 若商品已有同名自定义单位（如手填草稿已建「袋」），三元组会覆盖其克重并置默认——
  这是预期行为（规格区是「包装换算」的权威入口）。

### 行布局微调（2026-12-19，mobile）

用户要求「规格数量和规格单位应该放在一行」。移动端商品表单规格区改为：**包装单位独占一行**（带说明
`productSpecHint`），下一行 `Row` 放「规格数量（flex 2）+ 规格单位（flex 3）」；web 端本来就是三元组
同一行，未动。验证：`flutter analyze` 0 error/warning，商品域与解析器测试 78/78。
