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
移动端粘贴导入「手动匹配填错后无法修改」（matched 行 InkWell 被 `status == unmatched` 限定不可展开，web 端 `openEditor` 无状态限制可随时重选；改 matched/unmatched 均可展开 + 箭头常显，三分支选择整体覆写、取消保留原匹配）：详见 [BUGFIX_移动端粘贴导入匹配后无法改绑.md](agent_doc/BUGFIX_移动端粘贴导入匹配后无法改绑.md)
记价新增/编辑页商家下拉截断（移动端记价表单读 `merchantListProvider` 只拉第一页 20 条 → 第 21/28 名的「苏果超市明发江湾新城店」「美道家梦之城店」消失；编辑页三个调用方传同一份第一页列表；`MerchantRepository.fetchAll` 按 total 翻页取全 + `loadEditScreenMerchants` 失败兜底；web 三处 `limit:100` 单页收敛到 `fetchAllMerchants()`，QuickFillView 内联循环同步收敛）：详见 [BUGFIX_记价商家下拉截断.md](agent_doc/BUGFIX_记价商家下拉截断.md)

对比页热力图满高到页面底端（`HeatMapCanvas` 新增 `fill` prop：**文档坐标量测**（rect.top+scrollY，免疫切 tab 遗留滚动位——视口坐标会把可用高度量大、48px 滚动条根因）+ floor + resize 时 invalidateSize+重 fit；heatmap tab 激活时容器去 `pb-8`（!important 高优先级覆盖，弃负 margin hack——会被 v-window overflow:hidden 裁底）；nextTick 溢出自校正兜底；篮子说明叠放地图左下角，右下角图例）：详见 [FEATURE_热力图满高视口.md](agent_doc/FEATURE_热力图满高视口.md)

保存按钮位置 Duo 提示非 Duo 设备误显示（对话框 `isDuo` 判定（第十八轮）漏了第二十二轮的 `isFoldableScreenShape` 比例闸门——普通 iPhone 真机可能上报角状遮挡区（右上 144×82 恰好满足簇几何特征）→ `hasDuoCluster` 误真 → 提示照显；补比例闸门与壳层 `_isDuo` 同口径；测试 helper 改显式传 layout+MediaQuery 尺寸并补「非 Duo 真机角状遮挡区」回归用例）：详见 [BUGFIX_保存按钮位置Duo提示非Duo误显示.md](agent_doc/BUGFIX_保存按钮位置Duo提示非Duo误显示.md)

相似商品「追加条码」成功后结束新增流程并带回旧商品（编辑态留页防丢改；web 补 append_barcode 动作 + returnTo 回填；建组先弹名称对话框，两端；后端 actions 新增 append_barcode）：详见 [BUGFIX_相似商品追加条码与规格组命名.md](agent_doc/BUGFIX_相似商品追加条码与规格组命名.md)
对比页物价指数与成本趋势方向相悖（指数=成对比率中位数、趋势=各区自己的加权均价：基准 606 种全量 vs 浦口 30 天新鲜 153 种便宜货；改：趋势统一到「所有对比项共同有记录的商品」+ 去 30 天上限，与指数同一逐商品口径；web 本地 handler 指数同步改 ¥/斤；移动端图表改「篮子均价趋势」+ 悬浮带 / 斤；web basketNote 顺带修掉错误的「按记录数取前 50」）：详见 [BUGFIX_对比页趋势共同篮子口径.md](agent_doc/BUGFIX_对比页趋势共同篮子口径.md)
上架合规与提交材料（App Store / Google Play / 中国区准入：账号注销、隐私政策与注册同意勾选、明文流量收敛、审核备注模板与材料清单）：详见 [STORE_SUBMISSION.md](agent_doc/STORE_SUBMISSION.md)
后端/管理端合规运维（管理端配置逐项合规对照、高风险「谨慎提供」清单、日志与备份义务、国区专项、只读自检 SQL、移动端配合项）：详见 [COMPLIANCE_ADMIN_GUIDE.md](agent_doc/COMPLIANCE_ADMIN_GUIDE.md)
商品规格（净含量/包装量 spec_amount/spec_unit_id，成对语义）/ 记价默认数量优先级（规格 > 1 个记价偏好单位折算 > 1）/ 质量数量按斤附注显示（用户级开关，整半斤才附注）/ 名称规格解析三端同族正则（backend/web/mobile spec_parser）/ 克隆变体批量建（详情页「创建同组变体」弹层，stripSpec+档名+后缀，复制规格不复制条码）/ 列表按规格组聚合开关（页内分组折叠）：详见 [FEATURE_商品规格与斤附注.md](agent_doc/FEATURE_商品规格与斤附注.md)

拍照读营养成分表（AI vision：provider 图片通道 complete_with_image ×4 / ai_policy scope 化 + nutrition_scan 配置块与分 scope 每日上限 / GET+POST /nutrition/scan-label 只识别不落库 / 三端拍照→框选→压缩→预填+基准+包装名 / 本地模式浏览器直连 / 管理端面板 / 隐私政策与相册相机权限文案；顺修详情页 ENERGY_FACTORS 方向写反）：详见 [FEATURE_拍照读营养成分表.md](agent_doc/FEATURE_拍照读营养成分表.md)

### 最新修复记录
- 拍照读营养成分表（AI vision，2026-12-19，backend+web+mobile+本地模式）：`ai_policy` scope 真正生效（`resolve_ai_credentials(db,user,scope)` 按场景取 provider/超时、留空跟随 meal_plan；上限与用量按 scope 计数 + 场景 `daily_limit`；新增 `nutrition_scan` 配置块，可单独 `enabled=false`、`provider`、`timeout_seconds=90`、`daily_limit=null`；空串/浮点容错）。四个 provider 加 `complete_with_image`（openai_compat image_url data URL / anthropic image base64 block + max_tokens 4096 / claude_code 临时文件+--add-dir / codex ImageInput）。新端点 `GET/POST /nutrition/scan-label`：可用性 reason（scope_disabled/method_rule/not_configured/byok_unavailable/limit_reached）、文件头判类型+6MB、`normalize_scan`（GB 28050+英文标签词表→稳定 key、编号/限定符/并写单位/千分位/基准写法、警告返回 code+参数、≤40 项）、失败重试 1 次、用量 ok/fallback/error；无表 422。web：`NutritionLabelScanButton.vue`（拍照/选图 capture=environment → vue-advanced-cropper → 1600px JPEG → 上传；可用性/剩余次数/用完禁用）+ 营养草稿对话框与商品/原料详情编辑态四处接入 + `product_name` 预填空名称；本地模式 `aiComplete(images)` + `/nutrition/scan-label` handler（`resolveLocalScanAi`、`sniffImageType`、同套归一化）。mobile：`NutritionLabelScanRepository` + 扫描按钮（`showAppBottomSheet` 拍照/选照片、image_picker 1600/85 + image_cropper 自由框选、SnackBar 含警告）+ `NutritionEditScreen` 接入（`_applyScan` 替换行+基准；行加 `ObjectKey` 重建下拉否则 initialValue 不更新）+ 新增商品/原料草稿表单 `onScanned` 预填名称 + 三语 19 键 + Info.plist 权限说明。管理端 AiConfigView 新增面板（不用 v-model.number 防空串）。隐私政策默认文案补照片共享说明；后端 10 条 msgid 追加 en_US/ar .po 并重编 .mo（快照核对旧译文 0 改动）。**顺修**：web 两个详情页 `ENERGY_FACTORS` 写反（kJ→kcal 曾乘 4.184）；`HeatMapCanvas` 一条中文 console.warn 改英文。**验证**：后端新增 59 例 + 相关回归 131 过（5 例存量真实库/提议隔离失败与本次无关）；web build ✓ / check:i18n ✓ / check:i18n:sources ✓（忽略 specParser/unitOptions 单位名词表）/ test:utils 99/99 / SFC 未定义绑定审计全 ok / tsc 新文件 0 报错；mobile analyze 0 error/warning、新增 13 例、全量 992 过 / 16 失败与基线同数（既有 NutritionEditScreen 测试注入假扫描仓库避 Dio 计时器）。详见 [FEATURE_拍照读营养成分表.md](agent_doc/FEATURE_拍照读营养成分表.md)
- 规格三元组修正：包装单位=数量×标准单位落到自定义单位（2026-12-15，web+mobile，无后端改动）：用户实测「采用 1.2kg」单位写不进（根因：units 表 name=「千克/克/升/毫升」而 abbreviation=kg/g/L/mL，按 name 匹配恒失配 → 三端 findSpecUnit 双匹配）；规格区改三元组（包装单位 count 类｜数量｜标准单位 mass/volume），三元组齐时 upsert 一行自定义单位 is_default=true（新建走单位草稿负 id 随 persistEntityDrafts 落库；编辑态拉 /units 反推初值、保存后同名 update/缺则 create）→ 记价默认单位自动切「袋」+换算链全通（此时规格预填自动=1 袋闭环）；包装单位纯手选不解析名称（用户反馈名称不会写「一袋」——已移除 parsePackageWord）+ 包装单位下拉按常用包装优先排序（袋/包/盒…在前，41 个 count 单位里袋原本第 13）；mobile 删 productSpecPairRequired 阻断改半对静默（散装留空可保存）。验证：web build+i18n+utils 85/85；mobile analyze 0、商品域 90/90、全量 980/16 基线同数。详见 [FEATURE_商品规格与斤附注.md](agent_doc/FEATURE_商品规格与斤附注.md)
- 克隆变体批量建 + 列表按规格组聚合 + 遗留收敛（2026-12-14，web+mobile，无后端改动）：详情页「创建同组变体」（web 基本信息卡图标 / mobile ⋮ 动作表两处 + `showAppBottomSheet`）：档名一行一个批量建，命名 = stripSpec(源名)+档名+lastSpecSuffix，复制规格、不复制条码（一档一码，之后扫码补挂）；源商品无组时以基底名建组（initial_product_id=源商品），变体逐个 setSpecGroup；营养走组层。列表演(web switch / mobile 顶栏图标)聚合开关默认关：仅对当前页按 spec_group_id 分组折叠，组行「N 个档位（本页）」，成员行复用原 item 构建（mobile 复用 `_buildItem` 保留原索引与加载更多）；web 该文件模板有注入改写行，改动走结构化正则。遗留收敛：QuickFill 新行选中商品按规格预填数量（走 fetchProductSpec 因 autocomplete 是精简对象）；mobile 粘贴导入默认单位读记价偏好（AuthRepository，失败回退斤）。**验证**：web build+check:i18n+utils 84/84；mobile analyze 0 error/warning，新增 product_variants_aggregate_test 2 例，全量 979 过/16 失败与上轮基线逐条同数零新增。详见 [FEATURE_商品规格与斤附注.md](agent_doc/FEATURE_商品规格与斤附注.md)
- 对比页物价指数与成本趋势方向相悖（2026-12-11，backend+web+mobile）：截图实证 指数 浦口 134.8（比基准贵）但趋势图同日 浦口 13.49 < 湖滨 17.39。本地库只读复算精确复现（134.85 / 13.49 / 9.4）：指数=成对商品比率中位数（浦口仅 163/606 共同），趋势=各区**自己的**加权均价——基准 0 个 30 天新鲜商品（平均 106 天没记录）触发「全超期放开」用全 606 种（含贵货），浦口只用 30 天内新鲜的 153 种便宜货，**商品组合**主导方向相反。修：/summary 趋势统一取「所有对比项共同有记录」的商品交集（无数据项不参与交集、自身趋势为空，一张图不被空地区拖垮）+ `_basket_daily_series` 去 30 天上限（上限按各区自己的记录日到期，会再次漂移）→ 与指数同一「最近有记录日当日价、365 天窗口、前向携带」逐商品口径；共同篮子实测排序与指数一致（浦口 12.16 > 溧水 8.33 > 湖滨 7.14）。web 本地 handler 同步（指数从每标准单位 cardPrice 改 ¥/斤 + 共同篮子 + staleDays:null）。文案：篮子注明「趋势取对比项共同有记录的商品」，顺带修 web basketNote 错误的「按记录数取前 50」（那是热力图口径）；移动端对比图标题改「篮子均价趋势」（启用闲置 key）、CostTrendChart 加 title/unitSuffixInTooltip（默认关不影响详情页），悬浮「13.49 CNY / 斤」对齐 web。**验证**：test_comparison 27/27（新增基准独有贵货不得抬高基准趋势线用例：旧口径 20、新口径 10）；web build ✓ + check:i18n ✓。**遗留**：web 概览区间下拉只切片 30 天不重取（移动端已有联动）；指数中位数 vs 趋势加权均值仅剩二阶差异。详见 [BUGFIX_对比页趋势共同篮子口径.md](agent_doc/BUGFIX_对比页趋势共同篮子口径.md)
- 相似商品「追加条码」不结束流程 + 建组不能自定义命名（2026-12-11，mobile+web+backend）：新增商品页相似商品点「追加条码」（同一商品只是条码不同）成功后只弹 SnackBar 留在原页——`_appendBarcodeToSuggestion` 不 pop 不返回结果，而记价页调用方本来就会用 `push<ProductFormResult>` 的返回回填旧商品；web 的 append_barcode 更是死代码（后端从不发该动作、面板无标签）。修：后端 `find_similar` 带 barcode 且该商品名下无此码时 actions 头部插 `append_barcode`（已有码仍 use_existing）；移动端成功后新增态 pop 并带 `getProduct(targetId)` 回给调用方（记价页自动回填旧商品）、编辑态只把条码从当前表单移走留页（不丢未保存修改），失败透传「条码已存在」不再错用「合并失败」；web 面板补按钮，「直接使用/追加条码」成功走 `finishWithExistingProduct`——有 returnTo（计价/快速填写跳来）写 `barcode-price-return` 跳回由既有 consume 通道回填，否则开详情；本地模式 similar 的条码改「单条码字段+product_barcodes 表」合集并同发 append_barcode。建组：两端此前都静默用对方商品名建组（后端本来就接受自定义 name，纯前端补输入）——移动端 `_SpecGroupNameDialog`（独立 StatefulWidget，controller 自释放：showDialog 返回后立刻 dispose 会撞退场动画重建）、web 名称对话框，均预填对方名、错误留框可改可重试（同原料重名）。**顺带修两个既有崩溃**：`_applyJoinGroup` 先设 `_specGroupId=新组` 再异步拉组列表，中间帧下拉 value 不在 items → DropdownButton 断言炸（真实建组也触发，修为同帧就地补进 `_specGroups`）；`ingredient_detail_screen` `push<bool>` 接 `ProductFormResult` 类型不匹配（go_router Completer<T?> 抛错、刷新分支永远走不到）。条码输入框补 onChanged setState（widget 配置上一次 build 已定型，手输条码按钮不刷新）。**验证**：后端 similar actions 新用例 + 全文件过；移动端新增 3 用例（新增态追加→退出带回旧商品 / 建组对话框自定义名 / 编辑态追加→留页+条码移出）28/28、analyze 0；web build + check:i18n ✓。**经验**：ListView(children:) 子项滚进视口才 materialize（表单底部区块不 drag 就 find 不到）；探针 fake 少 override 加载方法会让编辑态永远转圈 → pumpAndSettle 超时误判死循环；全量测试基线漂移为 **14 例**（多了 no_unlocalized_user_text）。详见 [BUGFIX_相似商品追加条码与规格组命名.md](agent_doc/BUGFIX_相似商品追加条码与规格组命名.md)
- 保存按钮位置 Duo 提示非 Duo 设备误显示（2026-12-10，mobile）：非 iPhone Duo 设备打开「个人中心 → 保存按钮位置」也显示「如果显示了侧边栏，则保存按钮固定在侧边栏上部分」——该提示只对 Duo 尾缘竖条成立（竖条工具栏会把保存按钮收进去），普通 iPhone 没有侧边栏。根因：第十八轮给对话框加提示时的 `isDuo = hasDuoCluster || edge != unspecified` 漏了第二十二轮补的 `isFoldableScreenShape` 比例闸门（普通 iPhone 真机遮挡区形态不可靠，可能上报右上 144×82 这类恰好满足簇几何特征「贴侧边+靠角+非整宽整高」的角状遮挡区 → `hasDuoCluster` 误真）。修复：`profile_screen.dart` 判定补 `isFoldableScreenShape(MediaQuery.sizeOf(context))`，与壳层 `_isDuo` 同口径（壳层多 `_seenDuo` 仅作姿态切换瞬帧兜底；对话框打开时竖条若真在显示，scope 信息必已就位）。**验证**：测试 helper `pumpProfileWithDialog` 改显式传 `DuoLayoutInfo layout`+`Size size`（设置 `tester.view` 物理尺寸——旧 helper 不设尺寸，默认测试面 800×600 比例 0.75 反而像折叠屏，挡不住真机场景）；新增「非 Duo 真机角状遮挡区」（402×874 + 右上 144×82，能过簇过滤）回归用例，修复前该用例必失败；profile_screen_test 15/15 过、analyze 0 error/warning（仅存量 deprecation info）。**经验**：后补的全局闸门要回头 grep `hasDuoCluster|VerticalBarEdge` 盘点所有既有 Duo 决策点；「是不是 Duo」= 信号过滤（簇几何）+ 设备形态闸门（屏幕比例）两层，缺一不可。详见 [BUGFIX_保存按钮位置Duo提示非Duo误显示.md](agent_doc/BUGFIX_保存按钮位置Duo提示非Duo误显示.md)
- 记价新增/编辑页商家下拉截断（2026-12-06，mobile+web）：新增价格记录下拉里没有「苏果超市明发江湾新城店」（倒序第 21 名）「美道家梦之城店」（第 28 名）——移动端记价表单读共享 `merchantListProvider`，其 `load()` 只拉第一页 20 条、表单页从不翻页；编辑页三个调用方（价格列表/商品详情/原料详情）传的也是同一份第一页列表，价格列表保存后的商家名反查同样截断（老商家显「未知商家」）。库内两家店数据正常（`is_open=1`），纯分页截断，第 21–28 名共 8 家老店同批消失。修复：`MerchantRepository.fetchAll()` 按 total 翻页取全（单页 100、10 页兜底）；记价表单改本地全量列表 + 可注入 `merchantRepository`（不再依赖共享 provider，顺带消除 `load()` 污染列表页分页状态）；`price_record_edit_screen.dart` 新增共享 `loadEditScreenMerchants()`（失败返回空列表不阻塞打开编辑页）；web 端 `PriceRecordForm.vue`/`PricesView.vue`/`QuickPriceRecordDialog.vue` 三处单页 `limit:100`（本地 28 家不触发、生产 >100 家复现）收敛到新 helper `api/merchants.ts fetchAllMerchants()`，QuickFillView 内联循环同步收敛。**验证**：新增「首页放满 100 家时第 101 位的店也在下拉里」回归用例（断言翻两页取全、保存带对 merchantId），表单测试改经 `merchantRepository` 注入 fake；`price_list_screen_test` 补本地 dio adapter；merchants+prices 测试通过（仅 3 例 apple_map 既有基线）、analyze 0 error/warning、web build ✓。快速填写页的 map 版 `_fetchAllMerchants` 留待后续收敛（逻辑等价，避免牵动其测试缝）。详见 [BUGFIX_记价商家下拉截断.md](agent_doc/BUGFIX_记价商家下拉截断.md)
- 移动端粘贴导入「手动匹配填错后无法修改」（2026-12-05，mobile）：粘贴导入页 matched 行的 InkWell 被 `status == unmatched` 限定不可展开（手动匹配选错 / 自动匹配命中后均无法改），而 web 端 `PasteImportDialog.vue` 的 `openEditor(row)` 无状态限制、所有非 invalid 行均可点击重选。修复：`_buildRow` 的 InkWell onTap 恒为 `_openEditor`（invalid 行走另一分支不受影响）+ 展开箭头 matched 也显示；三个选择分支本就整体覆写 productId/ingredientId/mode，取消保留原匹配，无需状态处理；展开态仍保持移动端「搜索从空白开始、不预填商品名」的既有取舍。**验证**：新增「matched 行可重新匹配：取消保留原商品，改绑后按新商品导入」用例，全文件 11/11 过、analyze 0 error（仅存量 deprecation info）。详见 [BUGFIX_移动端粘贴导入匹配后无法改绑.md](agent_doc/BUGFIX_移动端粘贴导入匹配后无法改绑.md)
- 对比页「原料·商品 / 菜谱·试算」标签页空白（2026-12-04，web）：提交 `31bbfd50`（分开添加原料/商品下拉）把模板写成 `v-model="ingredientSelection.ids"`/`productSelection.ids`，脚本里实为 `ingredientSel`/`productSel`（前者从未存在）→ v-model 编译产物 `_ctx.ingredientSelection.ids` 渲染时在 undefined 上取 `.ids` 抛 TypeError → 「原料·商品」VWindowItem 渲染失败整块空白（Vuetify useLazy 选中才挂 slot，错误只在点开 tab 时爆）；「菜谱·试算」模板经编译器全量核对无错误绑定，空白属连带（渲染错误中断调度队列后续作业 + VWindow 局部状态不恢复，直到刷新）。修复：两处 v-model 改回 `ingredientSel.ids`/`productSel.ids`（与 watch/mergedOptions 既有用法一致）。**排查方法（可复用）**：`compileScript` 拿 `bindingMetadata` 后 `compileTemplate` 编译模板，产物里凡 `_ctx.` 引用即「脚本里不存在的绑定」——修复前全模板恰好只有这两个。**验证**：编译器复查未知绑定清零 + web build ✓。详见 [BUGFIX_对比页两个标签页空白_未定义绑定.md](agent_doc/BUGFIX_对比页两个标签页空白_未定义绑定.md)
- 对比页篮子趋势首屏空态与热力图底图切换（2026-12-04，web）：**① 趋势图首屏空白**——`PriceTrendChart`「按对比维度」模式的默认勾选（前 3 条序列）靠 `watch([viewMode, comparisonSeries])`（非 immediate）驱动，而 CompareView 用 `v-if="summary"` 在数据到位后才挂载组件，挂载时序列已就位且 viewMode 已是 'merchant' → watcher 永不触发 → `selectedMerchantIds` 恒空 → 空态；「切综合」走 avg 分支有主序列所以能显示、「切回按地区」才首次触发 watcher 补勾选。修复：watcher 加 `immediate: true`（其它页面异步加载路径走 hasComparison=false 早退，行为不变；菜谱分析页「按地区」同 bug 一并修复）。**② 热力图切换不了底图**——`HeatMapCanvas` 底图在 initMap 写死（engine prop 无人传恒 OSM）、无切换 UI。修复：挂载先拉 `/merchants/map-config`（与商家地图同源：enabled+default+天地图 key；本地 proxy 已有路由），右上角 `v-btn-group` 切换（OSM 短标签、可用 ≤1 隐藏、**配置拉取失败不出切换器**不擅自放开未配置的中国地图）；切底图**销毁重建地图实例**（百度瓦片要 `L.CRS.Baidu` 非标准 CRS，单图换瓦片层行不通；CRS 缺失告警回退 OSM）；落点按 `getCoordinateSystem` 换算（amap/tencent→gcj02、baidu→bd09）+ fitBounds 用换算后坐标（顺带修复「WGS84 原样画在中国底图偏 ~500m」的隐患，此前默认 OSM 未暴露）；天地图带 key+Annotion 注记层。**验证**：web build ✓ + check:i18n ✓（无新增 key）。详见 [BUGFIX_对比页篮子趋势首屏空态与热力图底图切换.md](agent_doc/BUGFIX_对比页篮子趋势首屏空态与热力图底图切换.md)

