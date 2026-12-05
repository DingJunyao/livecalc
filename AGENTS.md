# 生计 - 生活成本计算器

## 项目概述

这是一个全栈的生活成本计算器应用，旨在帮助用户记录商品价格、计算烹饪成本、优化生活开支。

### 核心功能
- 📝 商品价格记录 - 记录不同时间、不同地点的商品价格
- 🍳 菜谱成本计算 - 根据价格记录计算菜谱成本
- 🥗 营养成分分析 - 基于 USDA 数据库的营养分析
- 📍 地图与路线规划 - 集成地图服务，计算出行成本
- 📊 生活成本报告 - 生成每日、每周、每月报告
- 💰 多币种支持 - 支持多种货币
- 🌏 多单位转换 - 支持公制/市制/英制转换
- 🔐 用户认证 - 支持 JWT 认证和邀请码注册

## 系统架构

```
livecalc/
├── backend/              # 后端服务 (FastAPI)
│   ├── app/
│   │   ├── api/        # API 路由定义
│   │   ├── core/       # 核心配置与安全
│   │   ├── models/     # 数据库模型
│   │   ├── schemas/    # Pydantic 模式
│   │   ├── services/   # 业务逻辑层
│   │   └── utils/      # 工具函数
│   ├── alembic/        # 数据库迁移
│   └── tests/          # 测试用例
├── frontend/            # 前端应用 (Vue 3)
│   ├── src/
│   │   ├── api/       # API 客户端
│   │   ├── components/ # 可复用组件
│   │   ├── stores/    # Pinia 状态管理
│   │   ├── views/     # 页面视图
│   │   └── router/    # 路由配置
│   └── public/         # 静态资源
├── docker-compose.yml   # Docker 编排
└── README.md           # 项目文档
```

## 技术栈

### 后端 (FastAPI)
- **框架**: FastAPI - 现代化的 Python Web 框架
- **ORM**: SQLAlchemy - Python SQL 工具包和对象关系映射
- **迁移**: Alembic - 数据库迁移工具
- **认证**: Python-JOSE + Passlib - JWT 认证和密码哈希
- **任务调度**: APScheduler - 任务调度器
- **异步任务**: Celery（可选）- 分布式任务队列

### 前端 (Vue 3)
- **框架**: Vue 3 - 渐进式 JavaScript 框架
- **构建工具**: Vite - 新一代前端构建工具
- **状态管理**: Pinia - Vue 的官方状态管理库
- **路由**: Vue Router - 官方路由管理器
- **HTTP 客户端**: Axios - Promise 基础的 HTTP 客户端
- **地图**: Leaflet - 开源地图库
- **图表**: Chart.js - 简单灵活的图表库

### 数据库
- **开发**: SQLite - 轻量级嵌入式数据库
- **生产**: PostgreSQL / MySQL - 企业级数据库

### 容器化
- **容器**: Docker - 容器化平台
- **编排**: Docker Compose - 多容器应用编排
- **Web 服务器**: Nginx - 高性能 Web 服务器

## 模块说明

### 后端模块
- **auth** - 用户认证与授权
- **products** - 商品价格记录与历史追踪
- **locations** - 地点管理与地图服务
- **nutrition** - 营养数据库与匹配算法
- **recipes** - 菜谱管理与成本计算
- **reports** - 报告生成与统计分析

### 前端模块
- **auth** - 登录/注册页面
- **dashboard** - 仪表盘与概览
- **products** - 商品管理界面
- **recipes** - 菜谱管理界面
- **locations** - 地点与地图界面
- **reports** - 报告与统计界面

## API 端点

### 认证 API
- `GET /api/v1/auth/config` - 获取注册配置
- `POST /api/v1/auth/register` - 用户注册
- `POST /api/v1/auth/login` - 用户登录
- `POST /api/v1/auth/refresh` - 刷新令牌
- `GET /api/v1/auth/me` - 获取当前用户信息

### 核心 API
- `GET/POST /api/v1/products/` - 商品价格记录
- `GET/POST /api/v1/locations/` - 地点管理
- `GET/POST /api/v1/nutrition/` - 营养数据
- `GET/POST /api/v1/recipes/` - 菜谱管理
- `GET/POST /api/v1/reports/` - 报告统计

## 开发规范

### Python 代码规范
- 使用 Black 进行代码格式化
- 使用 isort 进行导入排序
- 使用 Flake8 进行代码检查
- 使用 MyPy 进行类型检查

### JavaScript/TypeScript 代码规范
- 使用 Prettier 进行代码格式化
- 使用 ESLint 进行代码检查
- 遵循 Vue 3 最佳实践

### Git 工作流
- 使用 Conventional Commits 提交规范
- 保持主分支稳定
- 功能开发在特性分支进行
- 通过 Pull Request 进行代码审查

## 环境变量

### 后端
- `DATABASE_URL` - 数据库连接字符串
- `SECRET_KEY` - 应用密钥
- `JWT_SECRET_KEY` - JWT 签名密钥
- `REGISTRATION_REQUIRE_INVITE_CODE` - 是否需要邀请码注册

### 前端
- `VITE_API_URL` - 后端 API 地址（默认为 `/api/v1`）

## 开发情况

本项目为 monorepo 项目，包含前端和后端。

### 前端

技术栈：TypeScrPt + Vue + Vite

目录：`frontend`，所有前端相关操作均在此目录下进行。

开发 URL：`http://localhost:5173`

通常会打开浏览器调试。如果需要启动浏览器测试，请确保优先看已经打开的浏览器（优先级：Edge > Chrome > Chromium）会话，而非新开浏览器（不管是用 Playwright 还是使用对应的 MCP）。尤其是在本地（纯前端）版本的功能测试中，因为数据存储在 localStorage 中，新开浏览器会话并不会读取已有会话的 localStorage。

响应式设计。开发时要兼顾不同地图引擎和桌面、移动端的体验。

目前需要考虑的地图引擎如下：

- 高德地图
- 百度地图（分为 GL 版本和 Legacy 版本，前者常用，后者只在一些特殊场景下使用）
- 腾讯地图
- Leaflet：目前支持高德地图、百度地图、腾讯地图、天地图、OpenStreetMap。

所有前端的修改都必须确保构建通过。

### 后端

技术栈：Python + FastAPI

目录：`backend`，所有后端相关操作均在此目录下进行，并且使用虚拟环境。

开发时使用 `uv` 管理：`backend/pyproject.toml` 为 PEP 621 `[project]` 格式（uv 可直接读取），`uv lock` + `uv sync` 安装依赖（含 dev 组），可选依赖 `uv sync --extra celery --extra redis`。

虚拟环境：`backend/.venv`（uv 默认位置）；Python 版本由 `backend/.python-version`（3.11）固定，与 Docker 镜像 `python:3.11-slim` 一致。

所有后端的修改都必须确保无语法错误。

### 数据库

数据库：`backend/.env` 文件中指定。一般情况下为 `backend/data/livecalc.db`。

数据库操作优先使用相应的 MCP。

开发过程中不要自行修改数据库，除非开发者明确允许此操作。

表结构需要变动时，除了维护 alembic 外，还需要提供对应的 SQL 脚本，包括一下数据库引擎的版本：

- SQLite
- MySQL
- PostgreSQL（未启用 PostGIS 支持）
- PostgreSQL（启用 PostGIS 支持）（如与 PostGIS 无关，则不需要此项）

### 测试

所有操作均需确保无语法层面上的报错，构建、编译通过。

不要在对话中启动服务，因为我已经启动了自动重载的前端、后端服务。

### 记录要点

当某项开发工作完成、告一段落或有关键性进展时，需要自动记录要点。用户要求记录要点时，也要记录。

要点按照以下的索引记录。

注意：为了节约 token，即便用户要求记录到 AGENTS.md，也要按照下面的索引记录。

定期清理最新修复记录，以减少 token 消耗。保留 10 条最近的修复记录。

### 各端体验一致性

移动端 app 在体验上要与 web 前端保持一致。

尽管移动端 app 在 UI 上偏向于原生，但功能上要保持一致，比如：价格列表，每项能够看到的内容要一样。

## Tips

> 来自 Claude Code 的 Inspect 工具。

### Overall

Before writing any fix, trace the full data flow for this bug: from database query → serialization → API response → frontend rendering. Show me what each layer returns at each step, and identify exactly which layer the bug is in. Do NOT propose a fix until you've completed this trace.

Before writing any SQL, run \d tablename or SELECT column_name, data_type FROM information_schema.columns WHERE table_name='tablename' to verify the exact column names and types. Then write your SQL using only confirmed column names.

Use a subagent to explore and map out the full codebase structure for feature, including all files, functions, and data flows involved. Return a detailed map. Then I'll review it before we start implementing step by step.

### Code Quality

Always verify column names, field names, and API paths against the actual codebase before writing SQL or making edits. Never guess — use Grep or Read to confirm the correct name.

### Debugging

When fixing bugs, always trace the full data pipeline end-to-end before proposing a fix. For backend→API→frontend flows, check: (1) DB query/storage, (2) serialization (_to_response or schema), (3) API response shape, (4) frontend consumption.

Before creating new data mappings or lookups, always check if the data already exists in related tables (e.g., entity_unit_overrides, existing product/ingredient records). Use Grep to search for existing implementations.

### Database

When working with PostgreSQL, never use JSON LIKE queries or naive/aware datetime comparisons without explicitly checking compatibility. Prefer ilike for text, and always ensure datetime objects are timezone-aware before comparison.

For boolean columns in SQL INSERT/UPDATE statements, always use true/false (SQL literals), not 0/1 (integers). Python False does not automatically map correctly in all ORMs.

### Architecture

When the user reports a permission/error issue, do not just add a permission check or toggle on the endpoint. First understand the intended UX flow — some operations should not exist as separate endpoints at all (e.g., image deletion should be part of recipe update, not a standalone DELETE).

## Testing

After editing Python files that may be cached (__pycache__, .pyc), remind the user to restart the server or clear cache before testing, to avoid false negatives where the fix appears not to work.

## 项目索引

本项目文档已模块化拆分，按需加载以提高性能。详细信息请按需查看 `./agent_doc` 目录下的对应文件。

所有与智能体（包括但不限于 Claude Code、Codex、ZCode、Deepseek Harness）相关的文档，都放在 `./agent_doc` 目录下。并且，在这里描述文档内容，以便索引。

如：部署说明：详见 [DEPLOYMENT.md](agent_doc/DEPLOYMENT.md) 和 [QUICKSTART.md](agent_doc/QUICKSTART.md)；开发时的规则，详见 [DEV_RULE.md](agent_doc/DEV_RULE.md)

价格计算逻辑（原料综合价 / 菜谱成本：每商品最近价 → 30 天参与上限 → 全部超期放开 → 按权重加权）：详见 [FEATURE_商品加权价格机制.md](agent_doc/FEATURE_商品加权价格机制.md)
自定义单位嵌套（1箱=12盒）/ 商品改名同步价格记录 / 保存按钮位置：详见 [FEATURE_自定义单位嵌套与保存按钮位置.md](agent_doc/FEATURE_自定义单位嵌套与保存按钮位置.md)
自定义单位显示折算（si_factor 口径：质量→kg、体积→L）：详见 [BUGFIX_自定义单位显示si_factor口径.md](agent_doc/BUGFIX_自定义单位显示si_factor口径.md)
移动端价格单位下拉（基准列表同源）/ 单位编辑整页化 / 换算系数移除 / 继承原料单位：详见 [BUGFIX_移动端价格单位下拉与单位编辑体验.md](agent_doc/BUGFIX_移动端价格单位下拉与单位编辑体验.md)
VS Code 打不开 Flutter 运行调试（Windows 桌面构建失败：CMake 生成器 VS18/VS17 不匹配 + v143 工具集缺 ATL）：详见 [BUGFIX_VSCode_Flutter调试打不开.md](agent_doc/BUGFIX_VSCode_Flutter调试打不开.md)
移动端原料搜索下拉「完整词为空、短词有结果」（IME 组合态同文本二次通知导致 pending Future 被取消）：详见 [BUGFIX_移动端IME重复组合态下拉为空.md](agent_doc/BUGFIX_移动端IME重复组合态下拉为空.md)
新增商品/原料页内置「自定义单位 / 营养信息」（端内按钮 + 草稿 + 负数 id 拓扑落库；商品勾选「新增对应原料」时附加数据仍写商品层级，原料则写原料层级；web 对话框 / 移动端整页）：详见 [FEATURE_新增商品页自定义单位与营养信息.md](agent_doc/FEATURE_新增商品页自定义单位与营养信息.md)
移动端搜索下拉防抖（商品关联原料 / 黑名单 / 价格商品 / 粘贴导入 / 原料合并 / 菜谱原料，300ms + 请求序号）：详见 [BUGFIX_mobile_search_ime_debounce.md](agent_doc/BUGFIX_mobile_search_ime_debounce.md)
价格趋势图「区间内无新记录则空白」（区间取数需覆盖最近一次记录 + 逐日 as-of）：详见 [BUGFIX_价格趋势区间无记录空白.md](agent_doc/BUGFIX_价格趋势区间无记录空白.md)
近月价格筛选 / 价格趋势「只有今天有记录」仍空白（判据改「as-of 携带起点是否存在」+ `backfillSparse`）/ 记价默认单位联动（`no_recent_price`）：详见 [BUGFIX_近月价格筛选与图表空白与默认单位.md](agent_doc/BUGFIX_近月价格筛选与图表空白与默认单位.md)
收藏（原料 / 商品 / 菜谱；列表心形 + 仅看收藏 + 收藏置顶 + 聚合页 + 合并/导出导入联动 + 本地模式）：详见 [FEATURE_收藏.md](agent_doc/FEATURE_收藏.md)
移动端扫码「命中本库条码却毫无反应」（服务端能力开关字段被当结果闸门）：详见 [BUGFIX_移动端扫码无反应.md](agent_doc/BUGFIX_移动端扫码无反应.md)
营养基准「每 X 单位」（含自定义单位，含缩放折算）/ 新建默认五项（能量随偏好、钠 mg）/ 空保存不记录（web + 后端 + 移动端）：详见 [FEATURE_营养基准与默认项.md](agent_doc/FEATURE_营养基准与默认项.md)
AI 一餐推荐（多道菜套餐保底主食 / AI 组合+规则降级 / 一句话偏好 / 整餐重搭+单道换 / 7天去重 / AI 使用策略层 BYOK+每日上限）：详见 [FEATURE_AI一餐推荐.md](agent_doc/FEATURE_AI一餐推荐.md)
试算页（一顿/一日搭配 / 菜谱+原料+商品条目 / 求值 vs 目标 / 成本 as-of 趋势 / 设为今日联动推荐 / 本地模式）：详见 [FEATURE_试算页.md](agent_doc/FEATURE_试算页.md)
AI 与机翻配置页打不开（`GET /admin/translation-config` 序列化丢掉 meal_plan / ai_policy 区块 + `_merge_default_config` 回滚存库策略）：详见 [BUGFIX_AI配置页白屏.md](agent_doc/BUGFIX_AI配置页白屏.md)
缺失 i18n 键（`plans.takeToPlanner` / `common.save` / `common.cancel` / `localErrors.planNotFound`；`check:i18n` 的 keys 模式只比语料间一致性、查不出）与本地模式方案条目求值 `ReferenceError`：详见 [BUGFIX_缺失i18n键与本地模式方案求值.md](agent_doc/BUGFIX_缺失i18n键与本地模式方案求值.md)
试算页添加条目五层连坑（模板调用未定义的 `searchRecipes` / `typeLabel`；v-autocomplete 默认 `return-object=false` 把 id 当对象用 → `recipe_id` 被 JSON 丢掉 → 400；`formatNumber(value, locale, options)` 参数位写错 → 渲染期 TypeError；**后端 `async` 引擎未 `await` + `Decimal / float` → 合计恒 0**）：详见 [BUGFIX_试算页添加条目报错.md](agent_doc/BUGFIX_试算页添加条目报错.md)
试算页二级页面缺返回按钮（参照菜谱详情）：详见 [BUGFIX_试算页二级页面返回按钮.md](agent_doc/BUGFIX_试算页二级页面返回按钮.md)
试算页独立路由（`/plans/new` + `/plans/:id`，二级页面可直达/刷新）与列表卡片增强（成本 / 营养素 / 30 天成本迷你图）：详见 [FEATURE_试算页独立路由与列表卡片.md](agent_doc/FEATURE_试算页独立路由与列表卡片.md)
试算页列表 NRV / 详情全部营养素（复用菜谱详情的营养来源组件）/ 各条目成本占比 / 成本走势价格区间 / 条目宽屏多列并可跳实体详情：详见 [FEATURE_试算页营养成分与成本分析.md](agent_doc/FEATURE_试算页营养成分与成本分析.md)
移动端试算页列表卡片补成本 / 营养素 / NRV / 30 天迷你图，条目可点进实体详情，求值餐次按分组推导：详见 [FEATURE_移动端试算页列表卡片与条目跳转.md](agent_doc/FEATURE_移动端试算页列表卡片与条目跳转.md)
详情页趋势图「综合/按商家」切换（原料/商品各商家价格趋势对比；商家 chips 多选默认前 3 家，纯前端分组 + 同口径 as-of，无后端改动）：详见 [FEATURE_商家价格趋势对比.md](agent_doc/FEATURE_商家价格趋势对比.md)
快速填写商家下拉缺店（移动端 `GET /merchants` 不带参数 → 后端默认 limit=10 按创建时间倒序截断；Web 硬编码 limit=100 同类隐患；两端改按 total 翻页取全）：详见 [BUGFIX_快速填写商家下拉截断.md](agent_doc/BUGFIX_快速填写商家下拉截断.md)
趋势图只在真实记录日画点（原料/商品/菜谱成本/方案走势统一；菜谱与方案趋势由后端新增 `has_record`，前端 `symbolSize=0` 表示 as-of 携带日）：详见 [FEATURE_趋势图仅记录日画点.md](agent_doc/FEATURE_趋势图仅记录日画点.md)
原料趋势图显示替代/回退/从属折算价（与菜谱成本同一降级链 direct→fallback→name_match→recipe→contains；后端 `/ingredients/{id}/price-series`，前端虚线 + 区间带 + 「含替代/从属」开关默认开）：详见 [FEATURE_原料趋势替代从属折算.md](agent_doc/FEATURE_原料趋势替代从属折算.md)
商品/原料「关联与换算」（两两等式 `1 提 = 5 包` / `3 kg 鲜 = 1 kg 干`；单位与密度内展示；direct → entity_link → fallback → recipe → contains；本地模式）：详见 [FEATURE_商品原料关联与数量换算.md](agent_doc/FEATURE_商品原料关联与数量换算.md)
替代/回退关系换算系数（干/鲜 `1 kg 干 = 3 kg 鲜`；原料折算归层级关系，关联页聚焦商品包装链）：详见 [FEATURE_商品原料关联与数量换算.md](agent_doc/FEATURE_商品原料关联与数量换算.md)
Web 价格记录图标去货币化（侧栏 + PWA 快捷方式 prices.png；`mdi-currency-cny` → `mdi-receipt-text-outline`，对齐移动端 `receipt_long`）：详见 [FEATURE_PWA快捷方式图标.md](agent_doc/FEATURE_PWA快捷方式图标.md)
新增商品页「新增对应原料」（原「新建同名原料」改为可填写名称/分类/别名；名称留空或同名用商品名，不同则建对应原料并让商品挂在其下；后端 `reuse_existing` + 跳过自动同名商品；web 对话框 / 移动端整页）：详见 [FEATURE_新增商品页新增对应原料.md](agent_doc/FEATURE_新增商品页新增对应原料.md)
商品/原料「各商家价格」含已软删记录（价格记录列表已隐藏、商家价仍显示；商品/原料商家价、最近价、历史价、`sort_by=price_records` 分支补 `ProductRecord.is_active` 过滤）：详见 [BUGFIX_商品商家价含已软删记录.md](agent_doc/BUGFIX_商品商家价含已软删记录.md)
移动端商品保存报「保存失败，请重试」（表单把留空条码/品牌以 "" 提交，撞 `products.barcode` 唯一约束里的历史 `''` 行；后端 create/update 统一空串归一化 NULL）：详见 [BUGFIX_商品空条码保存失败.md](agent_doc/BUGFIX_商品空条码保存失败.md)
个人中心「饮食偏好」合并 AI 推荐设置（AI 卡片移入对话框 / 单按钮保存营养目标+预算+AI 方式 / 预算标签跟随默认币种 / 营养目标与预算仍在 AI 打分与试算目标中使用）：详见 [FEATURE_个人中心饮食偏好合并AI推荐.md](agent_doc/FEATURE_个人中心饮食偏好合并AI推荐.md)
快速填写价格系统数字键盘 + 币种跟随商家地区（`NumericKeypad` 全 App 仅此一处、其余数字输入均已系统键盘；币种读商家 `effective_currency` 去显式选择；web 草稿恢复补币种同步）：详见 [FEATURE_快速填写系统键盘与币种跟随商家.md](agent_doc/FEATURE_快速填写系统键盘与币种跟随商家.md)
编辑价格记录换绑商品（三层都堵死：后端 `ProductRecordUpdate` 无 product_id、web 编辑 payload 不带、移动端只读；更新端点校验+商品名快照+按新商品重算标准量；所有编辑入口（列表/商品详情/原料详情）统一可换绑商品、编辑对话框字段集对齐；本地模式同步快照）：详见 [BUGFIX_编辑价格记录无法换商品.md](agent_doc/BUGFIX_编辑价格记录无法换商品.md)
移动端 AppBar 标题截断（预算公式 360−56−Σ48/64+；商品/原料详情 4 actions+chip 只剩 ~3 汉字、试算详情 4 平铺按钮、营养编辑 en 清空按钮 184px、关联关系 en/ar 文案超预算；删 8 处冗余刷新、试算详情 ⋮ 合并、营养编辑标题固定+实体名/清空移 body、en/ar 文案缩短；原料/商品详情标题保留类型标签（名称 Flexible+chip ≈5 汉字）；动态标题页长按看全名（AppTitleTooltip，7 处接入）；回归测试 `app_bar_title_budget_test` 按宿主字体逐屏测量）：详见 [BUGFIX_移动端AppBar标题截断.md](agent_doc/BUGFIX_移动端AppBar标题截断.md)
今日推荐餐卡 NRV 双百分号（mobile `formatPercentValue` 自带 %，`_nrvSuffix` 模板又拼一个 → `NRV xx%%`；web 无此问题）：详见 [BUGFIX_移动端推荐餐卡NRV双百分号.md](agent_doc/BUGFIX_移动端推荐餐卡NRV双百分号.md)
试算新增/编辑态隐藏「设为今日」（与保存按钮相邻易混淆；「设为今日」只留列表行与移动端详情 ⋮）：详见 [FEATURE_试算新增编辑隐藏设为今日.md](agent_doc/FEATURE_试算新增编辑隐藏设为今日.md)
试算原料条目营养为空（火腿肠脂肪未计入；后端改用 NutritionCalculator 同口径：best 营养行 + 缺项商品加权平均回填 + 数量经实体换算链）：详见 [BUGFIX_试算原料营养为空火腿肠脂肪.md](agent_doc/BUGFIX_试算原料营养为空火腿肠脂肪.md)
新增商品「新增对应原料」自动带入未匹配的关联原料文字 / 表单页（新增编辑原料、商品、菜谱、商家、方案）隐藏底栏与侧栏 tab / 价格记录商家下拉选中后释放焦点 / 营养默认单位除能量与七项宏量营养素外统一 mg：详见 [FEATURE_表单体验与营养默认单位.md](agent_doc/FEATURE_表单体验与营养默认单位.md)
试算成本不随数据范围变化（X-Region 机制完好但 meal_plan_service 三条成本链路全漏传 region_id；evaluate 与 cost-trend 在 service 公共汇合点解析范围，菜谱/原料/商品 + 走势 + has_record 全链路套 apply_region_filter；推荐打分经 evaluate_plan 一并生效；本地模式无范围通道属既有缺口）：详见 [BUGFIX_试算成本不随数据范围变化.md](agent_doc/BUGFIX_试算成本不随数据范围变化.md)
用户自定义计算范围（多地区组合：user_calc_scopes 表 + users.default_calc_scope_id；region_subtree_ids/apply_region_filter/X-Region 头支持多地区子树并集去重（tuple 可哈希作缓存键）；/api/v1/calc-scopes CRUD；两端默认范围选择器与会话切换器接自定义选项；本地模式不在范围）：详见 [FEATURE_自定义计算范围.md](agent_doc/FEATURE_自定义计算范围.md)
记价搜索不到商品时新增商品闭环（复用扫码未命中模式：web sessionStorage+returnTo 跳 /data/products 预填名称、移动端 push ProductFormPrefill 返回 _selectProduct；web 校验放宽为「选商品或输名字其一」+修 Vuetify validate() 恒 truthy；快速填写返回优先回填同名行）：详见 [FEATURE_记价搜索不到商品时新增商品闭环.md](agent_doc/FEATURE_记价搜索不到商品时新增商品闭环.md)
跨地区物价对比一期（批量对比端点 /api/v1/comparison（regions/summary/entity-prices，sparklines 同口径）+ Web /compare 对比页（概览物价指数/篮子趋势 + 原料·商品比价矩阵，复用 RegionMultiSelect）+ 两端详情页「商家｜地区」维度切换（趋势图按地区序列与按商家同构同口径）+ 移动端 CompareScreen 进「更多」；ProductRecordResponse 补 merchant_region_id；本地模式 handler 同步）：详见 [FEATURE_跨地区物价对比.md](agent_doc/FEATURE_跨地区物价对比.md)
跨地区物价对比二期（菜谱/试算成本对比：comparison 新增 recipe-costs / recipe-cost-trend / plan-evaluate-regions（草稿可用）/ plan-costs / plan-cost-trend 五端点；meal_plan_service 求值入口加显式 region_id 覆写（哨兵区分未传与显式 None）；Web 对比页第三 tab + 菜谱分析页维度切换（地区数据整形复用商家组件）+ 试算详情合计卡口径切换 + 对比态趋势换多地区图；移动端 CompareScreen 第三 tab + 试算详情合计卡切换）：详见 [FEATURE_跨地区物价对比.md](agent_doc/FEATURE_跨地区物价对比.md)
跨地区物价对比三期（商家物价热力图：GET /comparison/heatmap 单品/整体两模式（篮子指数中位数=100）+ 分位 buckets；Web HeatMapCanvas（Leaflet 统一渲染 circleMarker 五档着色+图例+popup）进对比页第四 tab；移动端 HeatmapCanvas widget（flutter_map 着色圆点+点按弹层）进 CompareScreen 第四 tab；本地 handler 同步）：详见 [FEATURE_跨地区物价对比.md](agent_doc/FEATURE_跨地区物价对比.md)
多条码 / 商品规格组 / 相似商品提示 / 删除品牌（product_barcodes 唯一事实+软删复活+新增直接/改删审核；product_spec_groups 共享营养（商品独立 > 组 > 原料）；GET /products/similar；合并迁移条码/别名/收藏/营养/组；品牌从 API/UI 移除，6 个未含品牌名称折叠；Alembic 20261201_0001/0002 + 三引擎 SQL；Web 本地 v7、移动端）：详见 [FEATURE_多商品条码与规格组.md](agent_doc/FEATURE_多商品条码与规格组.md)
自定义计算范围作为独立对比列（region_ids 项支持 `s<范围id>`：范围内地区 tuple 并集作为一棵合并子树；响应负数 resp_id=-(scope.id) + 范围名；9 个对比端点全支持；两端地区选择器范围整体加入/移除 chips；明发 vs 南京/三门峡场景）：详见 [FEATURE_跨地区物价对比.md](agent_doc/FEATURE_跨地区物价对比.md)
uv sync 空锁无依赖（pyproject 是 Poetry 格式 `[tool.poetry.dependencies]`，uv 只认 PEP 621 `[project]` → uv.lock 从首次提交起只有 babel；迁移 PEP 621 + `[tool.uv] package=false` + `.python-version` 3.11 对齐 Docker；venv 实为 `backend/.venv`）：详见 [BUGFIX_uv_sync空锁无依赖.md](agent_doc/BUGFIX_uv_sync空锁无依赖.md)
Mac 调试环境 iOS 构建通（xcode-select 停在 CLT → DEVELOPER_DIR 按次绕过；Xcode 26+ 模拟器 app 更名 DeviceHub；构建挂死两层根因：① Flutter 3.50 框架 dot-shorthand × riverpod_generator/drift_dev 封顶 analyzer 7.x → 删零使用的 riverpod_generator/annotation + drift 2.35.x + analyzer 14.7；② objective_c native-assets hook 拿不到 DEVELOPER_DIR（flutter 只透传 PATH）→ xcrun shim 验证通过；遗留 sudo xcode-select --switch）：详见 [BUGFIX_Mac调试环境iOS构建.md](agent_doc/BUGFIX_Mac调试环境iOS构建.md)
iPhone Duo 折叠屏适配调研（外屏 466×678@3x / 内屏 669×951·951×669@3x，Xcode 27.2 描述文件实证；UIScene/15.0/断点 600 已就位，内屏恰好命中 rail；缺口：切内外屏穿越断点丢 State、iOS displayFeatures 空缺需 foldable 桥接、外屏 678 矮档下 sheet 固定高 420/横屏 strip inset 待收敛；本机已有 Duo 模拟器；**尚未实施**；设计稿 v3 九版块（+Plate 09 web 端：md 960 vs Duo 951 差 9pt 根因 → L1 详情列档 md→sm/L2 viewport-segments 半折双 pane/L3 posture 检测边界；Safari 27.1 Feature Flags；Android Flutter displayFeatures 原生）（按官方 HIG 定调修订：尾缘竖条=Dynamic Island+状态+工具栏+tab bar 且页面操作入竖条/内屏竖屏例外保留标准横条/铰链虚线标注·全形态连续屏不分区/reserved regions 摄像头与折叠区/分屏列表在左/rail 顺序对齐 web 商品→原料/无 laptop 姿态；web 端见 Plate 09）见 `原型/iPhoneDuo适配设计稿.html`；**实施启动（2026-11-23，feat/mobile-app 未提交）：Phase 1 壳层（device_form.dart 形态判定 + Stack 树形恒定 + _EdgeRail 尾缘竖条 64w 图标无文字 + rail 顺序对齐 web 商品→原料）、Phase 2 菜谱卡（≥800 四列/固定高图 104/成本/份新键 recipeCostPerServing 三语）、Phase 6 compare 弹层 420→0.5×屏高；analyze 0 非弃用问题、全量测试 4 失败均为既有基线（stash 对照）、Duo 模拟器实测系统状态栏竖排确认；**首轮实测修正**：竖条 SafeArea 重复消费 84pt 保留区导致内容压成 0 宽（图标移位+点按失灵）→ 竖条宽度取 viewPadding.right、SafeArea 关闭 left/right、图标 20pt、加真实几何回归测试；首页展开三栏（≥780 三栏 / ≥560 两栏）；**二轮修正**：竖条只留 4 项（末项「更多」弹层），图标列按像素实测钉在距右缘 48pt（非条心 42）、设计稿同步 84 宽；**三轮修正**：分屏时竖条跟随系统条侧别（**权威信号 UITraitCollection.verticalBarEdge**，新增原生 DuoLayoutPlugin + dart vertical_bar_edge.dart + didChangeMetrics 重查；viewPadding 在分屏不可靠），竖向导航页面切换改上下滑动（shellPageSlideBegin，RTL 不镜像），折叠态摄像头在竖条下半段时导航项自动翻到顶部（reservedRegions(.occlusion)）；**Phase 3/4/5 完成**：试算详情 ≥820 左条目(2 列)+右合计/占比、走势与营养整行；商家 ≥820 左 350 列表+右全高地图；商品卡补别名 chips；**四轮**：竖条工具栏机制 ShellChrome（页面 publish primary/actions，折叠态/内屏横屏/分屏下标题栏动作与 FAB 移入竖条，接入首页/计价/菜谱/商品/原料/商家/试算详情）、实体详情 ≥820 双栏（DetailTwoColumn）、计价与试算列表 ≥620 两列/≥1100 三列、菜谱网格 669/678 三列；**五轮**：竖条工具栏统一 44×44/20pt + 后退置顶 + 避让系统簇；半折按折叠区（.division → DuoLayoutScope.foldX）分栏不跨铰链；商家全开地图 2/3；详情页顺序对齐 web 且动作入竖条；**六轮**：表单页保留竖条（后退+保存检查图标入竖条、隐藏 tab 与底部保存条，saveAppBarActions rail-aware 14 处调用点）、四个详情页按 web ≥960 CSS Grid 逐行配对、半折 foldX（division + 细高遮挡带兜底）断开分栏、商家全开 1:2；**七轮**：单列保持原顺序（DetailTwoColumn.rows.single）、后退键改 GoRouter.canPop、更多弹层自适应列数、商家商品价格卡两列、详情同排等高（IntrinsicHeight）与 1:1 列宽；**八轮**：竖条后退改 GoRouter.pop、一律按完全展开（删半折分支/商家恒 1:2/侧别只信 trait）、原料商品商家收藏列表 ≥620 两列 ≥1100 三列、Duo 无顶部簇时 removePadding 让标题栏贴顶；**九轮**：系统有竖条时折叠横屏也走竖条（shellModeFor 接 edge；此前误判底栏导致标题栏压摄像头/底栏左侧空白）、竖条工具在上 tab 贴底 + 底部簇让位；**十轮**：竖条高<620 只留 tab（工具回标题栏）、原料/商品/商家列表卡去掉记价按钮与箭头、菜谱详情顶部「图片+基本信息｜成本」对齐 web、展开竖屏 removePadding 贴顶；**十二轮**：矮横屏改全宽底栏（不缩进）、标题栏按遮挡区让位（高度/左右内边距）、底栏 removePadding 全宽、对比/收藏/试算接入竖条（FAB 入竖条）、收藏去箭头、个人中心补箭头；**第十三轮**：从模拟器日志拿到各姿态系统真实遮挡区（内屏竖屏右上 144×82 / 折叠横屏曲边在下右下 84×82 / 曲边在上左上 174×84）→ 让位全部改按矩形推导（`DuoBarInsets`：簇在顶→标题栏高=簇底边+按钮排到簇旁、簇在底→标题栏贴边+底栏让角）、统一 `ShellAppBar`（竖条模式标题栏零按钮，53 处接入 + 源码守卫测试）、浮层安全区在 Navigator 之上统一接管、SliverAppBar.toolbarHeight 默认 56 盖掉主题的坑、今日预估宽屏四项一行、`AdaptiveTabBar` 宽屏铺满；**第十四轮**：竖条动作按发布者路由各存一份（修个人中心残留「新增」/单位偏好残留对勾/菜谱分析页残留详情按钮——根因是 ShellRoute 的 builder 在 push 时不重建 + 单一槽位被旧页覆盖；壳层改监听 Router delegate 并走进 ShellRouteMatch 取真实地址）、自定义计算范围 FAB 收支栏、窄屏「更多」每行 4 项、展开竖屏标题栏内容对齐系统图标 48pt 光轴、今日预估阈值 560（卡内实际 605 才命中）、菜谱分析①②两卡一行 + 营养溯源卡内 ≥560 一行两个；**第十五轮**：宽底栏（展开竖屏/折叠横屏）的 tab 根页去掉返回键（`ShellChromeScope.tabRoot`，六个列表页接入）、返回键统一成带尾巴的 `arrow_back`（ShellAppBar 接管自动返回键）、后退无响应改 canPop→GoRouter.pop（PopScope 仍走 maybePop，无 GoRouter 的独立页面退回 Navigator）；**第十六轮**：展开瞬间原生返回空信息导致标题栏掉到状态簇下面（`_seenDuo` 记住 Duo + 相等判断补尺寸 + ≥600×800 兜底）、详情页分栏断点 820→600（折叠横屏/展开竖屏也分栏，卡头标题改可收缩防溢出）、粘贴导入页「复制模板｜解析并匹配」同一行（移动端 + web）；**第十七轮**：详情页分栏断点改回 820（折叠横屏/展开竖屏单列）、空遮挡区时沿用上一帧+补查 5 次+展开竖屏按实测几何兜底，保证标题栏按钮仍给状态簇让位）；**第十八轮**：个人中心「保存按钮位置」在 Duo 上加说明「有侧边栏时保存按钮固定在侧边栏上部分」（`saveButtonPositionDuoRailNote` 三语，仅 Duo 显示）；**第十九轮**：分屏左窗竖条上部分工具按「下部分按钮距屏幕的距离」让开上沿（无顶部簇时 `top = max(12, home indicator)`）；**第二十轮（回归修复）**：普通 iPhone/iPad 也会上报整条状态栏为 occlusion → 只把「贴侧边且靠近上下角、非整宽/整高」的遮挡区当 Duo 簇（`DuoLayoutInfo.clusters`），否则标题栏会跑到灵动岛上面、按钮被推出屏外）；**第二十一轮**：iOS 普通手机锁竖屏（`OrientationPolicy`：平板/折叠屏允许旋转，普通手机仅 portraitUp，冷启动发后即忘 + 壳层信息变化时重估）——普通手机横屏的灵动岛避让问题随之消失）；**第二十二轮**：真机 iPhone 13 Pro 标题栏顶进刘海 → 加 `isFoldableScreenShape`（短边/长边 ≥0.6 才算折叠屏）闸门，所有 Duo 决策（含方向策略）都要过；未知尺寸的 clusters 返回空；Duo 调试日志补 `clusters/mq/shape` 判据）：详见 [FEATURE_iPhoneDuo折叠屏适配调研.md](agent_doc/FEATURE_iPhoneDuo折叠屏适配调研.md)
弹键盘后正文只剩 ~80pt（iPhone 13 Pro；壳层 `_wrapPageMediaQuery` 用 Scaffold 之上的原始 MediaQuery 重新包页面，把已被外层 Scaffold 消费掉的 `viewInsets.bottom` 又带回 → 内层页面 Scaffold 二次扣键盘高度；改 `copyWith(padding).removeViewInsets(removeBottom: true)` + 390×844/键盘 329 断言正文 459 的壳层回归测试）：详见 [BUGFIX_弹键盘页面正文双扣键盘高度.md](agent_doc/BUGFIX_弹键盘页面正文双扣键盘高度.md)
移动端实测四轮（头像：**移动端缺 URL 归一化**——web 走 `resolveImageUrl`（绝对 URL/旧 `/static/images/` 前缀/storage key 四形态）而 App 直接拼 `/api/v1/images/<avatar>`，旧库值会 404 → 新增 `shared/utils/image_url.dart` 并收敛菜谱三处实现；热力图：fit bounds + 屏幕恒定 24px 点（iOS 最终改 **`Annotation` + 运行时位图**，彻底去掉米制半径与 zoom 回调依赖——`onCameraMove`/`getZoomLevel` 真机不可靠）；概览趋势：时间口径接 `setSummaryDays`（后端 /summary le=365）+ 刷新期间保留内容不再整块 spinner（图表重建导致区间回跳/滚动丢失）；图表地区改为跟随顶部已选地区（`showSeriesSelector=false`，去掉图内地区筛选）；**底部弹层统一入口 `showAppBottomSheet` 全量 20 处 + 源码守卫**；TabBarView 禁横滑 + AppleMap EagerGestureRecognizer；**第四轮真机**：iOS 热力图改屏幕固定像素 `Annotation` 位图（彻底去 zoom 依赖）+ 审图号角标、年视图失败显式化并回退口径（后端 `le=365` 需部署）、真机 debug 构建不能脱离工具启动 → 用 profile 构建装机验证）：详见 [BUGFIX_对比页tab滑动与地图手势和头像诊断.md](agent_doc/BUGFIX_对比页tab滑动与地图手势和头像诊断.md)
iOS App 图标 Liquid Glass（Icon Composer `.icon`：logo.svg 提取字形 + 品牌绿自动渐变；ictool 渲染 / actool 编译；pbxproj 接入并移除 AppIcon.appiconset；深色自动品牌绿、单色跟系统；Xcode 26+）：详见 [FEATURE_App图标LiquidGlass.md](agent_doc/FEATURE_App图标LiquidGlass.md)

热力图整体物价口径统一（概览物价指数与热力图整体物价计量不一致：概览=第一个选中地区=100、全量篮子、最近有记录日当日均价、比率中位数；热力图=全图商家中位数=100、`distinct()` 无排序前 50、最新一条不限时效；改：篮子按记录数降序稳定取前 50 + 365 天窗口内最近有记录日当日均价 + 30 天参与上限全超期放开并标 is_stale + 分位只取非陈旧商家；本地模式 handler 同步；web/移动端文案注明两处基准不同不可直接对比）：详见 [BUGFIX_热力图整体物价口径统一.md](agent_doc/BUGFIX_热力图整体物价口径统一.md)

对比页篮子趋势首屏空态与热力图底图切换（趋势图首屏空白：`PriceTrendChart` 默认勾选前 3 条序列靠非 immediate watcher，而对比页 summary 到位后才挂载组件、序列挂载时已就位 → watcher 永不触发 → 按地区模式无勾选空态，加 `immediate: true`（菜谱分析页按地区同受益）；热力图无底图切换：`HeatMapCanvas` 底图写死 OSM 无 UI，补右上角切换器（拉 `/merchants/map-config` 同商家地图、失败不出切换器）+ 切底图销毁重建地图实例（百度要 `L.CRS.Baidu`）+ 落点按 `getCoordinateSystem` 换算 wgs84→gcj02/bd09（顺带修复中国底图偏 ~500m 隐患）+ 天地图带 key+注记层）：详见 [BUGFIX_对比页篮子趋势首屏空态与热力图底图切换.md](agent_doc/BUGFIX_对比页篮子趋势首屏空态与热力图底图切换.md)

对比页「原料·商品 / 菜谱·试算」标签页空白（`31bbfd50` 把模板 v-model 写成 `ingredientSelection.ids`/`productSelection.ids`，脚本里实为 `ingredientSel`/`productSel` → 渲染时 undefined 取 `.ids` 抛 TypeError → VWindowItem（useLazy 选中才挂 slot，点开才爆）整块空白；菜谱 tab 模板经编译器核对无错误绑定，属渲染错误中断调度队列的连带受害；排查方法：compileScript 拿 bindingMetadata 编译模板、`_ctx.` 引用即未定义绑定）：详见 [BUGFIX_对比页两个标签页空白_未定义绑定.md](agent_doc/BUGFIX_对比页两个标签页空白_未定义绑定.md)

上架合规与提交材料（App Store / Google Play / 中国区准入：账号注销、隐私政策与注册同意勾选、明文流量收敛、审核备注模板与材料清单）：详见 [STORE_SUBMISSION.md](agent_doc/STORE_SUBMISSION.md)
后端/管理端合规运维（管理端配置逐项合规对照、高风险「谨慎提供」清单、日志与备份义务、国区专项、只读自检 SQL、移动端配合项）：详见 [COMPLIANCE_ADMIN_GUIDE.md](agent_doc/COMPLIANCE_ADMIN_GUIDE.md)

### 最新修复记录
- 对比页「原料·商品 / 菜谱·试算」标签页空白（2026-12-04，web）：提交 `31bbfd50`（分开添加原料/商品下拉）把模板写成 `v-model="ingredientSelection.ids"`/`productSelection.ids`，脚本里实为 `ingredientSel`/`productSel`（前者从未存在）→ v-model 编译产物 `_ctx.ingredientSelection.ids` 渲染时在 undefined 上取 `.ids` 抛 TypeError → 「原料·商品」VWindowItem 渲染失败整块空白（Vuetify useLazy 选中才挂 slot，错误只在点开 tab 时爆）；「菜谱·试算」模板经编译器全量核对无错误绑定，空白属连带（渲染错误中断调度队列后续作业 + VWindow 局部状态不恢复，直到刷新）。修复：两处 v-model 改回 `ingredientSel.ids`/`productSel.ids`（与 watch/mergedOptions 既有用法一致）。**排查方法（可复用）**：`compileScript` 拿 `bindingMetadata` 后 `compileTemplate` 编译模板，产物里凡 `_ctx.` 引用即「脚本里不存在的绑定」——修复前全模板恰好只有这两个。**验证**：编译器复查未知绑定清零 + web build ✓。详见 [BUGFIX_对比页两个标签页空白_未定义绑定.md](agent_doc/BUGFIX_对比页两个标签页空白_未定义绑定.md)
- 对比页篮子趋势首屏空态与热力图底图切换（2026-12-04，web）：**① 趋势图首屏空白**——`PriceTrendChart`「按对比维度」模式的默认勾选（前 3 条序列）靠 `watch([viewMode, comparisonSeries])`（非 immediate）驱动，而 CompareView 用 `v-if="summary"` 在数据到位后才挂载组件，挂载时序列已就位且 viewMode 已是 'merchant' → watcher 永不触发 → `selectedMerchantIds` 恒空 → 空态；「切综合」走 avg 分支有主序列所以能显示、「切回按地区」才首次触发 watcher 补勾选。修复：watcher 加 `immediate: true`（其它页面异步加载路径走 hasComparison=false 早退，行为不变；菜谱分析页「按地区」同 bug 一并修复）。**② 热力图切换不了底图**——`HeatMapCanvas` 底图在 initMap 写死（engine prop 无人传恒 OSM）、无切换 UI。修复：挂载先拉 `/merchants/map-config`（与商家地图同源：enabled+default+天地图 key；本地 proxy 已有路由），右上角 `v-btn-group` 切换（OSM 短标签、可用 ≤1 隐藏、**配置拉取失败不出切换器**不擅自放开未配置的中国地图）；切底图**销毁重建地图实例**（百度瓦片要 `L.CRS.Baidu` 非标准 CRS，单图换瓦片层行不通；CRS 缺失告警回退 OSM）；落点按 `getCoordinateSystem` 换算（amap/tencent→gcj02、baidu→bd09）+ fitBounds 用换算后坐标（顺带修复「WGS84 原样画在中国底图偏 ~500m」的隐患，此前默认 OSM 未暴露）；天地图带 key+Annotion 注记层。**验证**：web build ✓ + check:i18n ✓（无新增 key）。详见 [BUGFIX_对比页篮子趋势首屏空态与热力图底图切换.md](agent_doc/BUGFIX_对比页篮子趋势首屏空态与热力图底图切换.md)
- 热力图整体物价口径统一（2026-12-04）：**与概览物价指数不一致的三处根因**——①基准不同：概览 = 第一个选中地区 = 100，热力图 = 全图全部商家的中位价 = 100（商家多的便宜地区把中位数拉低，另一地区商家整体落红档）；②分位着色必造红档：五档按分位切永远约 25% 落深橙+红，某地区只有少数几家时整体同档；③商品组合偏差：概览先按商品算比率再取比率中位数（抗组合偏差），热力图每商家先平均成总价再互相比（只记过几样商品的商家被组合主导）。**另有实质 bug**：篮子 `distinct()[:50]` 无排序截断，组成非确定性。**后端 `comparison_heatmap` 改四点**：篮子按基准地区记录数降序 + product_id 升序稳定取前 50（`apply_region_filter` 的 join 须在 limit 之前，否则 `InvalidRequestError`）；每 (商家,商品) 从「最新一条不限时效」改「365 天窗口内最近有记录日当日均价」（同日多条取均价，复用 `_unit_price_per_jin`）；商家聚合加 30 天参与上限全超期放开并标 `is_stale`（与概览卡片价同规则）；分位只取非陈旧商家、全陈旧回退全部。中位数=100 基准保留（商家层面算不出逐商品比率，分档自解释），文案注明与概览不可直接对比。**本地 handler `getComparisonHeatmap` 同步五点**（篮子稳定排序 / 365d 窗口 + 本地日分桶最近记录日均价 / fresh 池 + merchantStale / 分位过滤非陈旧 / is_stale 改商家乡旧标记，不再用 `Date.now()`）。**文案**：`heatmapOverallNote`/`compareHeatmapOverallNote` 三语注明基准差异；web `basketNote` 注明「按记录数取前 50」（移动端 `compareBasketNote` 属概览全量篮子不改）。**验证**：test_comparison 17/17（新增 `test_comparison_heatmap_day_average_and_stale_fallback`：同日两条取均价 15 而非最新单条、仅 40 天前记录的商家 is_stale 且价格仍返回、分位只取非陈旧——注意 `round(0.5)=0` 银行家舍入，两家 fresh 时 p50 取较低价）；web build ✓ + check:i18n ✓（vue-tsc 1.8.27+TS5.9 启动即崩、stash 对照基线同样失败，属既有环境问题与本次无关）；移动端 arb 仅改值 key 不变。详见 [BUGFIX_热力图整体物价口径统一.md](agent_doc/BUGFIX_热力图整体物价口径统一.md)
- iOS App 图标改用 Icon Composer `.icon`（2026-12-03）：`mobile/ios/Runner/AppIcon.icon` 由 `frontend/public/logo.svg` 提取白色「生」字形 + `#558B2F` automatic-gradient 背景；`icon.json` + `Assets/` 为纯文本包，`ictool` 渲染、`actool`/Xcode 编译；pbxproj 加入 Resources（`lastKnownFileType=folder.iconcomposer.icon`）、删除 `AppIcon.appiconset`；`flutter build ios --no-codesign` 通过，`Assets.car` 含 Light/Dark/Tinted 1024×phone/pad + 旧系统 120/152 兜底（hasAlpha=no）；深色中性图层自动映射品牌绿、单色跟随系统色调；Xcode 26+ 要求（CI xcode-27 已满足）：详见 [FEATURE_App图标LiquidGlass.md](agent_doc/FEATURE_App图标LiquidGlass.md)
- 移动端第四轮（真机反馈，2026-11-30）：**① 头像真机仍不显示**——按用户要求跑真机`ding- iPhone`（iOS 27.3 无线）：第一次 `flutter run` 构建+安装成功但 **Dart VM Service 连不上**，且 iOS 14+ debug 构建不能脱离工具启动；改用 **profile 构建 + 探针写沙盒文件**（`devicectl device copy from --domain-type appDataContainer` 拷出）绕开 VM Service，拿到真机证据：`api-http status=200 type=image/webp bytes=44898 redirects=1`、`api-image decoded 360x360`——**真机网络→307→OSS→WebP 解码全通**，排除设备网络/解码，问题只在 App 侧 URL 值/会话 → `resolveImageUrl` 与 web 对齐（旧格式/绝对 URL/storage key）+ 失败时 `NetworkImage(url).evict()` 清 imageCache 失败项（否则同一 URL 恢复后也不重试）+ `[avatar] load failed:` 日志；真机已装最新 profile 构建可直接打开验证。**② 热力图彻底去 zoom 依赖**：iOS 改 **`Annotation` + 运行时生成位图图标**（`ui.PictureRecorder` 画 24dp 圆点+白边→PNG→`BitmapDescriptor.fromBytes`，按「分档色+dpr」缓存；MapKit annotation 图标天然屏幕固定像素），两端补 `MapAttribution` 审图号角标。**③ 年视图「无反应」**：上一版已接 `onRangeChange → setSummaryDays`；若后端仍旧版（`days` `le=90`）会 422 被静默吞掉 → 概览显示 `summaryError` 红色提示、`setSummaryDays` 失败**回退上次有效口径**、图表 `didUpdateWidget` 按父级口径同步下拉；**后端 `le=365` 改动需部署到线上**。**④ iOS 热力图坐标偏移**：数据库存 WGS84、中国区底图是 GCJ02，商家地图早在传给 MapKit 前 `wgs84ToGcj02`（`_appleNeedsGcj02=true`），热力图此前画原始坐标 → 偏 ~500m；本轮统一 `_display()`（中国区内换算、境外原样）覆盖初始中心/annotation/marker/fit bounds，iOS 恒换算、Android 按瓦片层 `gcj02` 标志（与商家地图同口径），坐标口径纳入 refit 签名。**验证**：analyze 0 error/warning；comparison/recipes widgets/shared 测试通过（仅 `price_record_form_sheet` 6 例既有基线）。详见 [BUGFIX_对比页tab滑动与地图手势和头像诊断.md](agent_doc/BUGFIX_对比页tab滑动与地图手势和头像诊断.md)
- 移动端第三轮实测修复（2026-11-30）：**① 头像「web 正常、App 看不到」根因=移动端缺 URL 归一化**——web 端图片一律走 `utils/image.ts resolveImageUrl`（绝对 URL 原样 / `/api/v1/static/images/` 直拼 / 旧格式 `/static/images/` 剥前缀 / storage key 转端点），App 的头像直接 `'$base/api/v1/images/$avatar'` 拼接；旧库里存 `/static/images/avatars/x.jpg` 或早期迁移写入的绝对 URL 时，App 会拼成 `/api/v1/images//static/images/...`、`/api/v1/images/https://...` → 404 回退首字母（**服务端已逐跳复验：prod 307 → `static.a4ding.com/lc/avatars/<key>/imageslim` 200 image/webp，Dart/Flutter/无 UA 全 200，排除服务端与网络**）；新增 `shared/utils/image_url.dart` 的 `resolveImageUrl`，`User.avatarUrl` 改走它，并**收敛菜谱三处各自实现**（recipe_detail `_imageUrlForKey` / recipe_summary `_firstImageUrl` / recipe_form `_fallbackImageUrl`）；`onForegroundImageError` 不再静默，`debugPrint('[avatar] load failed: <url> -> err')` 便于下次定位；单测 `image_url_test` 5 例 + user_test 增旧格式/绝对 URL 两例。**② 热力图圆圈**（用户定调「缩小时放大圆圈，不是放大时放大」=屏幕恒定尺寸）：`_dotPx` 36→**24**、Android 加 `_hitPx=40` 透明触控区；iOS `_appleZoom` 改为 `onCameraIdle` 时向原生 `getZoomLevel()` 校准（程序化 `moveCamera` fit 不保证触发 `onCameraMove`，zoom 停在初始 10 会让半径大 2^n 倍——「圈太大」直接原因），fit 后主动同步。**③ 概览切区间「重置页面」**：`loadingSummary` 时整块内容被 spinner 替换 → 图表卸载重建（区间回跳 30 天 + 滚动位丢失，请求快慢不同故「有概率」）；改为仅「无任何数据」才整块 spinner，刷新用图表顶部细进度条，`CostTrendChart` 新增 `initialRangeDays` 由父级口径初始化。**④ 图表地区跟随顶部**：`CostTrendChart.showSeriesSelector`（默认 true），对比页概览传 false —— 去掉「综合/按地区」切换与地区多选，序列即页面顶部已选地区，增删自动跟随。**验证**：analyze 0 error/warning；recipes/comparison/shared/utils/auth 测试全过（仅 price_record_form_sheet 6 例既有基线）。详见 [BUGFIX_对比页tab滑动与地图手势和头像诊断.md](agent_doc/BUGFIX_对比页tab滑动与地图手势和头像诊断.md)
- 移动端实测两轮（2026-11-29）：**头像（第一轮诊断有误，已更正）**——第一轮探查 OSS 错用 `lc/images/avatars/<key>` 全 404 → 误判「迁移丢文件 + 后缀应为 `?imageslim`」；第二轮用后端 `get_storage().url_for()` 实拼 URL 发现真实布局 `https://static.a4ding.com/lc/avatars/<key>/imageslim`（**无 images 段**；`/imageslim` 是 OSS 图片样式·分隔符 `/`，返回压缩 webp，**是有效配置勿改**）；按真实路径实测新旧头像 key 全 200、`S3Backend.exists()=True`，链路（App → `/api/v1/images/…` 307 → OSS 200 webp）逐跳验证全通，移动端代码无误（上传后有 `refreshUser()`）；**仍不显示时的排查**：①App 关于页看服务器是否重传那台 ②重传若走 web 需重启 App 刷新会话 ③设备到 CDN（公网 CNAME 至 `4ading.cn-shanghai.oss.aliyuncs.com`，证书有效）的网络。**教训：探查外部系统前先用被诊断方自己的代码拼一次真实 URL**。**第二轮修复**——①热力图「初始不缩放到全部点 + 点太小」：点集异步加载后地图停在默认视角（Android 无 refit、iOS 无 fit API）+ iOS 用米制 Circle(800m) 随缩放变小 → `heatmap_canvas.dart` 点集签名变化 post-frame refit（Android `MapController.fitCamera(CameraFit.coordinates padding48 maxZoom13)` / iOS `moveCamera(newLatLngBounds 48)`，单点 `newLatLngZoom(13)`）；两端统一 `_dotPx=36` 固定像素点，iOS 半径按 `156543.03392·cos(lat)/2^zoom` 换算成米使点恒 36px（onCameraMove 只记 zoom、onCameraIdle 才 setState）；②概览「时间口径根本没用」：`CostTrendChart` 区间下拉靠父级 `onRangeChange(days)` 重取数据而概览没接 → provider 加 `summaryDays`+`setSummaryDays(clamp 7..365)`，后端 `/comparison/summary` `le=90→365`（web 本地 handler 同步），概览图接 `onRangeChange`；③底部弹层「弹键盘后上沿顶出屏幕/钻进灵动岛」：统一入口 `app_bottom_sheet.dart`（`showAppBottomSheet`：useSafeArea+isScrollControlled+自动 viewInsets 底部 padding；`sheetListMaxHeight` 列表高度预留键盘）+ **全 App 20 处弹层全部切换**（试算条目选择 0.88×屏高也改自适应）+ 源码守卫测试（lib 下禁直接调 `showModalBottomSheet(`，仅入口本体豁免）。**验证**：后端 compileall ✓ + test_comparison 16/16；flutter analyze 0 error/warning；全量 features/shared/core 测试失败项均为既有基线（home_summary / merchants 3 例 apple_map / price_record_form_sheet 4 例，stash 对照复验）；守卫与对比测试全过。**边界**：favorites/ingredient_hierarchy TabBarView 仍横滑（待定调）；热力图地图区触摸滚动让位给地图（同商家地图）。详见 [BUGFIX_对比页tab滑动与地图手势和头像诊断.md](agent_doc/BUGFIX_对比页tab滑动与地图手势和头像诊断.md)
- 弹键盘后正文只剩 ~80pt（iPhone 13 Pro 输入不可用；根因：壳层 `_wrapPageMediaQuery` 为改 padding 用 Scaffold 之上的原始 MediaQuery 重新包页面，把外层 Scaffold 已消费的 `viewInsets.bottom` 又带回，内层页面 Scaffold 二次扣键盘高度 → 844−329−103−329≈83pt，与截图一致；修复：`mq.copyWith(padding: padding).removeViewInsets(removeBottom: true)`；回归测试 `scaffold_with_nav_bar_test.dart` 新增探针路由 `/products/1/edit`，390×844+键盘 329 断言正文 459（修复前 130）；router 72 例过、analyze 0 error/warning；iPhone 13 Pro 模拟器真壳层实测）：详见 [BUGFIX_弹键盘页面正文双扣键盘高度.md](agent_doc/BUGFIX_弹键盘页面正文双扣键盘高度.md)
- GitHub Actions iOS 构建 `flutter pub get` 失败（workflow 固定 Flutter 3.44.8 → Dart 3.12.2，凑不出 build_runner ^2.17.1 需要的 analyzer 14.7 / Dart ≥3.13，version solving failed；**不能反向降 build_runner**——那会让本机 Flutter 3.50 的 dot-shorthand 又挂死 codegen）：`build-ios.yml` 的 `flutter-version` 升到 **3.50.1** 与本地开发环境一致并加注释，确立「升 Flutter 时 workflow 的 flutter-version 与 `mobile/pubspec.lock` 必须一起改」；本地同口径复验 pub get（176 条仅 mirror URL 假变更已还原）/ build_runner 685 outputs / analyze 0 error；**第二轮**：pub get 过了又卡在 xcodebuild——`AppDelegate.swift` 的 DuoLayoutPlugin 用了 iOS 27 才有的 `UITraitCollection.verticalBarEdge` / `UIView.reservedRegions(kind:)`，`macos-latest`（Xcode 26.x / iOS 26 SDK）编译不过 → `runs-on: xcode-27`（预览镜像，含 Xcode 27.2 + iOS 27.2 SDK + CocoaPods 1.17.0）+ 显式 `xcode-select` 到 27.2（镜像默认 27.1）：详见 [BUGFIX_Mac调试环境iOS构建.md](agent_doc/BUGFIX_Mac调试环境iOS构建.md)
- 上架合规 P0 三项落地（合规扫描 rule pack v2.5.3：critical=0/high=5/medium=3，人工核查另发现 4 个阻断项）：**①账号注销**——`POST /api/v1/auth/me/delete`（`AccountDeleteRequest.password_hash`，前端 SHA-256 后传；最后一个管理员禁止自助注销），清理逻辑独立成 `app/services/account_deletion.py`：按外键顺序清 30+ 张表（本项目除 product_barcodes 外无 ON DELETE CASCADE），**他人引用的公开菜谱/商家匿名化保留**（`user_id=None`）而非物理删除（否则破坏他人方案/收藏），图片走 storage.delete + 清 image_tracking；`models/__init__.py` 补注册 operation_log / import_task / change_proposal / ingredient_merge_record（空库 create_all 缺表，测试先踩到 `no such table: operation_logs`）。单测 `tests/test_account_deletion.py` 3 例（隔离内存库 + dependency_overrides，不碰开发库）。**②隐私政策/用户协议**——`mobile/assets/legal/{privacy,terms}_{zh,en}.md`（阿语回退英文）+ `/legal/:doc` 顶层路由（redirect 白名单单独判 `isLegalRoute`，已登录不被弹回首页）+ 极简 Markdown 渲染页；注册页强制勾选同意（未勾选 SnackBar 拦截，3 个既有注册测试补 `_acceptLegal`）；个人中心常驻入口；公开托管版 `legal/*.html`（中英）。**③明文流量收敛**——iOS 删 `NSAllowsArbitraryLoads` 只留 `NSAllowsLocalNetworking`；Android 新增 `network_security_config.xml`（发布禁明文，仅 localhost/127.0.0.1/10.0.2.2；debug 变体全放开）+ `allowBackup=false`，APK 合并清单已复核。**校验**：APK 93.9MB 构建通过、4 个法律文档进包；`flutter analyze` 0 error（253 info 均存量）；auth/profile/router 测试通过（3 例失败为存量：locale_preferences 多传 format_locale、my_proposals 时区日期）。**合规信息可配置化（2026-11-27 同日补）**：后端新增 `system_config` JSON 键（compliance_ai/compliance_map/legal_docs，免迁移）+ 公开 `GET /api/v1/app/config`（AI/地图展示信息 + 法律元数据，不含密钥）+ `GET /api/v1/legal/{doc}?locale=`（正文）+ `GET /legal/{doc}`（HTML 页，商店链接直接用，**填 API 域名不要填 SPA 路由**）+ 管理端 `GET/PUT /api/v1/admin/compliance`；测试 `tests/test_compliance_config.py` 5 例（公开读取/默认文案/HTML/写入生效/正文覆盖，隔离内存库）。Web 新增「管理端 → 合规信息」`ComplianceView.vue`（AI 四类提供方 Claude Code / Codex / OpenAI 兼容 API / Anthropic 兼容 API 的展示名+模型名+备案号；地图 高德/百度/腾讯/天地图/OSM 的审图号；隐私政策/协议中英文正文 + 联系邮箱，清空回退内置默认；底部显示当前生效预览）+ 路由/仪表盘入口 + 三语 i18n（脚本 `frontend/scripts/add-compliance-i18n.py` 幂等按行插入，避免重排 locale JSON）。移动端：新增「关于」页（版本/服务器/联系方式/AI 模型与备案/地图审图号/法律入口）、法律文档改为**服务端优先**（读 `/legal/{doc}`，失败回退内置 assets）、首次出现 AI 来源推荐时一次性告知（5.1.2，可跳「关于」；SharedPreferences 不可用时静默跳过以免影响测试）。**用户澄清**：AI 提供方是 Claude Code / Codex / OpenAI 兼容 / Anthropic 兼容（前两者驱动本机工具，工具可再指向第三方模型），合规信息（模型名/备案号）应可填写并在关于页展示（未来支持多 API 各自信息）；**天地图可合规使用**（需填审图号），此前指南把它列为不合规属错误，已修正；隐私政策/协议放 Web 端由管理员编辑。验证：web build ✓ + check:i18n(+sources) ✓；后端 8 例过；flutter analyze 0 error。**仍待办**：演示服务器/账号、R8、年龄分级、隐私标签/Data safety、国区 App 备案与 AI 备案、图片鉴权+审核。详见 [STORE_SUBMISSION.md](agent_doc/STORE_SUBMISSION.md) 与 [COMPLIANCE_ADMIN_GUIDE.md](agent_doc/COMPLIANCE_ADMIN_GUIDE.md)。

