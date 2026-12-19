# FEATURE：拍照读营养成分表（AI vision）

> 2026-12-19。用户在工作包选向时选中的提效项：「新增商品步骤太麻烦，拍照读营养成分表」。
> 目标：给预包装食品拍一张营养成分表照片 → AI 识别 → 结果**预填**进营养编辑器（只预填不落库，
> 用户核对后走既有保存链路）。三端 + 本地离线模式均已接入，「一句话 AI 建档」为未选备选。

## 1. 架构

```
客户端：拍照/选图 → 框选（web vue-advanced-cropper / 移动端 image_cropper）→ 压缩 JPEG（长边 ≤1600）
   │  POST /api/v1/nutrition/scan-label  (multipart: file)
   ▼
后端 app/api/nutrition_scan.py
   ├─ scan_availability()：ai_policy.resolve_ai_credentials(db, user, scope='nutrition_scan')
   │    → scope 开关 → 用户 method（rule 拒绝 / system_ai 计数限额）→ provider ∈ VISION_PROVIDERS
   ├─ 文件头判断类型 + 6 MB 上限（不信任 content_type；后端不装图像库，压缩只在客户端做）
   ├─ get_translator(provider, section, timeout).complete_with_image(prompt, system, [ImagePart])
   │    openai_compat（image_url data URL）/ anthropic（image base64 block）/
   │    claude_code（临时文件 + Read 工具 + --add-dir）/ codex（ImageInput data URL）
   ├─ extract_json（容忍 ``` 代码块/前后噪声）→ normalize_scan（词表归一 + 警告码）
   ├─ 失败重试 1 次（输出非法/没有营养素）→ 仍失败 502
   └─ record_usage(db, user, 'nutrition_scan', method, provider, ok|fallback|error)
   ▼
客户端：结果填进编辑器行 + 基准（只改表单）；product_name 在名称栏为空时预填
```

- 只识别不落库：识别端点不写营养数据；保存仍走各端原有营养保存链路（提议/审核、基准、草稿落库不变）。
- 可用性端点 `GET /api/v1/nutrition/scan-label`：`{available, reason, method, provider, remaining}`，
  不含凭据。`reason`: `scope_disabled` / `method_rule` / `not_configured` / `byok_unavailable` /
  `unsupported_provider` / `limit_reached`。客户端：仅 `available` 或 `limit_reached` 时显示入口
  （后者禁用 + 提示），其余直接不渲染。

## 2. ai_policy 的 scope 化

- `resolve_ai_credentials(db, user, scope)` 的 `scope` 真正生效：每个场景一个配置块（`SCOPE_DEFAULTS`：
  `meal_plan` 与 `nutrition_scan`），provider 优先用场景自己的、留空跟随 `meal_plan.provider`；
  超时取场景自身的 `timeout_seconds`（默认 90）。
- 返回增加 `scope` 字段；不可用时返回 `{"method": "rule", "reason": ...}`（没有规则可降级的场景据此给提示）。
- 每日上限按 scope 计数：`count_today_system_ai_usage` / `system_ai_limit_reached(..., scope=)` 早就带
  scope 参数但调用方写死 `meal_plan`；新增 `scope_daily_limit(db, scope, user, policy)`：
  场景 `daily_limit` 优先（null=跟随 `ai_policy.daily_ai_limit`），用户级 `daily_ai_limit_override`
  仅在有限额时生效；空串/非数字按未设置处理（表单清空会存 `""`，不能让它抛异常）。
- `translation_configs` 新增区块（`DEFAULT_TRANSLATION_CONFIG` + `_merge_default_config` 自动补齐）：
  ```json
  "nutrition_scan": {"enabled": true, "provider": "", "timeout_seconds": 90, "daily_limit": null}
  ```
  `enabled=false` 时该场景不可用（照片会发给 AI 服务商，管理员可单独关闭）；`GET /app/config` 的
  `ai.nutrition_scan_enabled` 同步暴露。
- 管理端 `AiConfigView.vue` 新增「拍照读营养成分表（AI 识别）」面板：开放开关 / provider（「跟随餐食
  推荐（xxx）」+ 已启用项）/ 超时 / 每日识别次数（留空 = 跟随全局上限；不用 `v-model.number`，清空后
  会留空串）。`translationConfig.ts` 的 `DEFAULT_TRANSLATION_CONFIG` 镜像同步。

## 3. provider 图片通道（services/translate/*）

`Translator` 协议新增 `complete_with_image(prompt, system_prompt, images: Sequence[ImagePart])`，
`ImagePart(media_type, data)`：

| provider | 实现 |
| --- | --- |
| `openai_compat` | user content 数组：`image_url` data URL + `text`；temperature 0.1；**不传 max_tokens**（与 complete 一致，兼容端点口径不一） |
| `anthropic` | `image` base64 block + `text` block；`max_tokens` 提到 4096（整表 JSON 可能上千 token） |
| `claude_code` | 图片写临时目录（结束即删），提示里给路径让模型用 Read 看；`--add-dir <tmp>` 授权（否则 headless 读工作目录外被拒） |
| `codex` | `[TextInput(system+prompt), ImageInput(data_url), ...]` 作为一轮输入 |

## 4. 归一化（三端同口径）

- 提示词（后端 `SYSTEM_PROMPT` / web 本地 `SCAN_SYSTEM_PROMPT` 同一份）：只转写真实印有的数字；多列取
  「每 100 g / 每 100 mL」列、没有才取第一列并把基准写进 `basis`；NRV% 不转写；无表时输出
  `{"error": "no_label"}`。
- `extract_json`：容错代码块与前后文字，按括号配对找顶层 `{…}`（跳过字符串内括号）。
- `normalize_scan`：
  - 项目名 → 稳定 key（GB 28050 常见名 + 英文标签 + 别名，括注 `（酸）`、`（视黄醇当量）` 等剥离后再查），
    规范名与编辑器一致（`KEY_LABELS`，移动端 `_nutrientOptions` 词表）；表外项目 `key=null` 按原文建自定义行。
  - 数值：支持 `"1,822"`（千分位）、`"8.5"`/`"8,5"`（欧洲小数点）、`"8.0g"`（单位并写）、`"≤0.3"/"<0.5"`（限定符 → 录入该值并提示核对）、`"1822kJ"`。
  - 单位：`kJ/千焦/千卡/大卡/kcal/g/克/mg/毫克/μg/ug/mcg/微克/kg/ml/mL/L/IU` → 规范单位；焦耳 → kJ（×0.001）。
  - 基准：`{"amount","unit"}` 或「每份（30g）」「每100mL」文本；非质量/体积、≤0、缺省 → 回落 100 g 并警告。
  - 最多 40 项。
  - **警告是 code + 参数**（不是中文句子）：`value_unreadable/unit_unknown/duplicate/bound/unreadable/basis_fallback`，
    三端按各自 i18n 翻译（后端异常文案走 `app/locales` gettext 目录）。
- 单位换算到编辑器候选（三端 `coerceNutrientUnit` / `coerceScannedUnit`）：本来在候选里原样保留
  （标签 kJ 就填 kJ，方便对照包装核对）；不在候选里时能量 1 kcal = 4.184 kJ、质量 kg/g/mg/μg 互折；
  IU 等折不了原样返回 `allowed=false`，调用方把该单位补进候选。
- **单位字形坑**：web 定义表用希腊 μ (U+03BC)，移动端 `_nutrientOptions` 用微符号 µ (U+00B5)；
  移动端 `normalizeScanUnit` 统一转成 µ，否则下拉对不上。

## 5. Web（master）

| 文件 | 作用 |
| --- | --- |
| `frontend/src/utils/nutritionLabelScan.ts` | 纯函数：`extractJson` / `normalizeScan` / `canonicalNutrient` / `canonicalUnit` / `coerceNutrientUnit` / `scanWarningMessage` + 本地模式 `sniffImageType` / `resolveLocalScanAi` / `bytesToBase64` + `SCAN_*_PROMPT`（模块中文是提示词/项目名词表，已加入 `check-i18n` 忽略表） |
| `frontend/src/api/nutritionScan.ts` | `fetchNutritionScanStatus()`、`scanNutritionLabel(blob)`（multipart，超时 150s） |
| `frontend/src/components/nutrition/NutritionLabelScanButton.vue` | 拍照 / 选图（`capture="environment"` 调后置相机）→ `vue-advanced-cropper` 框选 → 长边 1600 压 JPEG(0.88) → 上传 → emit `scanned`；自身显示可用性/今日剩余次数/用完禁用；提示合并成一条（含警告） |
| `frontend/src/components/entities/EntityDraftNutritionDialog.vue` | 新增商品/原料草稿营养对话框接入（`applyScan` 替换行 + 基准，`scan` 事件上抛 `product_name`） |
| `frontend/src/views/data/ProductsView.vue` / `IngredientsView.vue` | 监听 `scan`：名称栏还空着时预填包装名称（商品页顺带触发规格解析） |
| `frontend/src/views/products/ProductDetail.vue` / `ingredients/IngredientDetail.vue` | 编辑态（有数据 / 无数据两种卡片）各放入口；`applyNutritionScan` 替换 `nutritionEditItems` + 基准 |
| `frontend/src/api/local/business/mealComposer.ts` | `aiComplete` 支持 images（多模态格式，不传图时请求体不变） |
| `frontend/src/api/local/handlers/nutrition.ts` + `proxy.ts` | 本地模式 `/nutrition/scan-label` GET/POST：浏览器直连 AI（场景 provider 优先、留空跟随餐食推荐；只能服务端跑的 claude_code/codex → 不可用）；文件头校验 + 6MB 上限 + 同套归一化 + 重试一次；错误码 `nutritionScan*` → `localErrors` |
| `frontend/src/views/admin/AiConfigView.vue` | 第四折叠面板「拍照读营养成分表（AI 识别）」 |
| `frontend/src/utils/translationConfig.ts` | 默认配置补 `nutrition_scan` 块（旧存档归一化补齐） |

顺带修：两个详情页的 `ENERGY_FACTORS` 方向写反（`{kcal: 1, kJ: 4.184}` 配 `value * F[from] / F[to]`
→ kJ→kcal 会乘 4.184；改为 `kcal: 1, kJ: 1/4.184`），手动切换能量单位不再算出离谱数值。

## 6. 移动端（feat/mobile-app）

| 文件 | 作用 |
| --- | --- |
| `mobile/lib/features/nutrition/models/nutrition_label_scan.dart` | `NutritionLabelScanResult` / `ScannedNutrient` / `ScanWarning` / `NutritionLabelScanStatus` 模型与 JSON 解析 |
| `mobile/lib/features/nutrition/repositories/nutrition_label_scan_repository.dart` | `status()` / `scan(bytes)`（multipart 显式 Content-Type、send 60s / receive 120s） |
| `mobile/lib/shared/utils/nutrition_label_scan.dart` | `normalizeScanUnit`（μ→µ）、`coerceScannedUnit`（与 web 同口径） |
| `mobile/lib/features/nutrition/widgets/nutrition_label_scan_button.dart` | 入口按钮 + 状态；底部弹层（`showAppBottomSheet`）拍照/选照片 + 隐私说明；默认取图 `image_picker`(1600/85) → Android/iOS `image_cropper` 自由框选 → 上传；结果提示（含警告）SnackBar；`imageLoader` / `repository` 可注入 |
| `mobile/lib/shared/screens/nutrition_edit_screen.dart` | 手动编辑页基准下接入扫描按钮；`_applyScan` 替换行（按行对象 `ObjectKey` 重建下拉，否则 `initialValue` 不更新）+ 基准；`onScanned` / `scanRepository` / `scanImageLoader` 参数 |
| `mobile/lib/features/products/screens/product_form_screen.dart` / `ingredients/screens/ingredient_form_screen.dart` | 草稿营养页 `onScanned`：名称栏为空时预填包装名称 |
| `mobile/lib/l10n/app_{zh,en,ar}.arb` + gen-l10n | `nutritionScan*` 19 键（三语） |
| `mobile/ios/Runner/Info.plist` | 相机 / 相册权限说明补「拍摄 / 选择营养成分表照片」 |

## 7. 隐私与合规文案

- 默认隐私政策 `backend/app/resources/legal/privacy_{zh,en}.md`：相机/相册用途补营养成分表；
  第三方服务新增「拍照识别营养成分：照片发给服务器配置的模型服务，服务器不保存照片，模型服务自身政策约束留存」。
- 管理端面板提示：照片会发送给所选模型服务，服务器不保存；`enabled` 开关可单独关闭。
- 客户端选择图片弹层/框选界面提示「照片会发送给 AI 服务，只用于本次识别」。

## 8. 后端文案与目录

- 新端点 10 条 msgid 追加进 `app/locales/en_US` 与 `ar` 的 `messages.po` 并用 Babel 重编 `.mo`
  （核对：旧 `.mo` 全量快照，重编后 342 条已有译文逐条一致，仅多出 10 条新条目）。
- `scripts/check_i18n_messages.py` 对新增文件 0 缺翻译（存量 129 条缺失与本次无关）。

## 9. 验证

- 后端新增：`tests/services/test_nutrition_label_scan.py`（47 例：提取 JSON、归一化全链路、警告码、
  英文标签、单位/基准、四种 provider 图片 payload 形状与临时目录清理）、
  `tests/test_nutrition_scan_api.py`（12 例：可用性各 reason、限额按 scope 计数与场景上限、
  成功/重试/无表/不可读/上游异常与用量记录、BYOK、闸门 403/400/503/429、文件头与大小校验不调模型、
  非管理员可用）、`tests/services/test_ai_policy.py` 追加 4 例（scope 解析、关闭/规则/未配置原因、
  分 scope 上限、空串/浮点容错）。相关回归 131 通过（5 例存量真实库/提议隔离失败与本次无关）。
- Web：`npm run test:utils` 99/99（含 `nutritionLabelScan.test.ts` 13 例）、`check:i18n` ✓、
  `check:i18n:sources` ✓（顺带把 HeatMapCanvas 一条中文 console.warn 改英文并忽略 specParser/unitOptions
  的单位名数据表）、`npm run build` ✓、SFC 未定义绑定审计（compileScript+compileTemplate 查 `_ctx.`）对
  改动文件全部 ok、`npx tsc --noEmit` 新改文件 0 报错。
- 移动端：`flutter analyze` 0 error/warning（259 info 与基线同性质，仅存量 material.dart 弃用提示）；
  新增 13 例（模型/工具 8 + 入口交互 5），定向回归全过；全量 992 通过 / 16 失败（与既有基线同数；
  含 `about_screen` 的 `no_unlocalized_user_text` 基线项）。既有构造 `NutritionEditScreen` 的 4 个测试
  文件注入 `FakeNutritionLabelScanRepository`（避免 initState 真实 HTTP 留下超时计时器）。

## 10. 经验

1. **scope 形参早就存在 ≠ 生效**：`resolve_ai_credentials(db, user, scope=...)` 与 `system_ai_limit_reached`
   的 scope 都在函数签名里，但 provider/超时/上限/用量全都写死 `meal_plan`；接第二个场景时把每条
   链路（配置块 / provider 解析 / 限额 / 用量）逐条过一遍。
2. **「警告」返回 code + 参数而不是拼好的句子**：识别归一化在后端、提示在三种语言前端渲染，
   句子必须由各端 i18n 拼（否则英文/阿语用户看到中文警告）。
3. **单位字形**：`μ` (U+03BC) 与 `µ` (U+00B5) 视觉一样、字符串不等——跨端传单位名必须归一。
4. **表单回显靠 widget 自身 State 的地方，整批替换数据要换 key**：移动端 `DropdownButtonFormField`
   的 `initialValue` 只在首次构建生效；拍照识别替换整批行后必须按行对象 `ObjectKey` 重建，否则下拉
   仍显示旧标签/旧单位（顺带修了删除中间行时的同类错位）。
5. **widget 测试里的隐式网络请求会留下 Dio 超时计时器**：`initState` 发起状态查询、测试在请求完成前
   结束 → `A Timer is still pending`。沿既有取数缝惯例给新依赖（`scanRepository`）注入假实现。
6. **图片压缩放客户端**：后端没装 Pillow，不能指望服务端缩图；服务端按文件头判断类型（不信任
   `content_type`）+ 限大小，客户端负责重采样到 1600px / JPEG。
7. `.po` 追加 msgid 后用 Babel 重编 `.mo` 是安全的，但应对比旧 `.mo` 快照确认既有条目译文未变
   （`msgfmt`/项目格式是「无注释、单行」；保持同格式避免无关 diff）。
