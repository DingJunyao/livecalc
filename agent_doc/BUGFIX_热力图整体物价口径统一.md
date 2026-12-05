# 热力图整体物价口径统一（与概览物价指数）

## 现象

用户反馈：对比页概览显示某地区（如三门峡）物价不高，但热力图「整体物价」模式下该地区几家超市全是红色。两个数字计量标准不一致。

## 根因：两套指数的口径差异

| | 概览物价指数（`/comparison/summary`） | 热力图整体物价（`/comparison/heatmap?mode=overall`，改前） |
|---|---|---|
| 基准 | 第一个选中地区 = 100 | 全图全部商家的中位价 = 100 |
| 篮子 | 基准地区近一年有记录的全部商品 | `distinct()` **无排序**取前 50——非确定性子集 |
| 每商品取价 | 地区内「最近有记录日」**当日多条均价**（365 天窗口） | 该商家**最新一条**记录（**不限时效**，几年前的老价也计入） |
| 聚合 | 先按商品算比率再取**比率中位数**（Jevons 式，抗商品组合偏差） | 每商家先加权平均成一个总价再互相比（商家只记过少数商品时被组合主导） |

三门峡全红的机理：

1. 基准不同：地图上商家多、价格便宜的地区会把「全图中位数」拉低，另一地区的商家整体高于中位数 → 落进高档；
2. 分位着色必然制造红档：五档按分位切，**永远约 25% 商家落在深橙+红**，某地区只有少数几家时容易整体同档；
3. 商品组合偏差：某超市只记过 3-5 样商品时，整体价被那几样主导。

## 改动

热力图无法完全复刻概览方法（单商家覆盖商品太少，算不出逐商品比率），本次统一「同一世界观」的取数与聚合口径：

### 后端 `backend/app/api/comparison.py`（`comparison_heatmap`）

1. **篮子稳定化**：`distinct()[:50]` → 按基准地区内记录数降序 + `product_id` 升序取前 50（`GROUP BY + ORDER BY count DESC, id ASC + LIMIT 50`；`apply_region_filter` 的 join 须在 `limit` 之前应用，否则 SQLAlchemy 报 `InvalidRequestError`）。
2. **取价窗口与粒度**：每 (商家，商品) 从「最新一条、不限时效」→ **近一年（365 天）内「最近有记录日」的当日多条均价**（同日取均价，与概览 `_region_price_data` 同口径）；折算改用现成的 `_unit_price_per_jin`（等价于原手写的 `record_standard_grams + record_price_in_user_currency × 500/grams`），删掉局部 import 与未使用的 `_resolve_weight`。
3. **30 天参与上限**：每商家 fresh = 最近有记录日在 30 天内的商品，全超期时放开（宁旧勿缺），放开时该商家 `is_stale=true`（与概览卡片价 `_entity_card_price` 同规则；`INGREDIENT_PRICE_STALE_DAYS` 与 `MERCHANT_PRICE_STALE_DAYS` 均为 30，陈旧语义不变）。
4. **分位只取非陈旧商家**，全陈旧回退全部（替代原先「任一商品最新记录」的 `is_stale_recorded_at` 判定与 `next(k for k in mp_latest ...)` 的 O(n²) 查找）。
5. `price_index = 商家价 / 全部商家价中位数 × 100` 的中位数基准**保留**（每张图自带参照系、分档自解释），docstring 与前端文案注明与概览指数不可直接对比。

### 本地模式 `frontend/src/api/local/handlers/comparison.ts`（`getComparisonHeatmap`）

同步以上五点：篮子按记录数降序取前 50、记录循环加 365 天窗口 + 按本地日分桶取「最近有记录日」均价（本地日经 `toLocalDayKey`）、商家聚合加 fresh 池与 `merchantStale`、分位过滤非陈旧商家、`is_stale` 改商家乡旧标记（不再用 `Date.now()` 对最新记录秒数判断）。

### 文案（web locales ×3 + mobile arb ×3）

- `compare.heatmapOverallNote` / `compareHeatmapOverallNote`：注明「全图商家中位数=100；与概览物价指数口径不同（概览以第一个选中地区为 100），不可直接对比」。
- `compare.basketNote`（web，仅热力图区显示）：注明「按记录数取前 50」。移动端 `compareBasketNote` 用于概览篮子趋势（全量篮子，无 50 上限），不改。

单品模式（`mode=item`）与整体模式共用同一条取价管道，同样受益（不再受「最新一条、不限时效」影响）。

## 验证

- 后端：`pytest tests/test_comparison.py` 17/17 通过（新增 `test_comparison_heatmap_day_average_and_stale_fallback`：同 (商家，商品) 同日两条记录取均价 (10+20)/2=15 而非最新单条；仅 40 天前记录的商家 `is_stale=true` 且价格仍返回；分位只取非陈旧商家）；`compileall` 通过。
  - 注意断言期望值时 `round(0.5)=0`（Python 银行家舍入）：两家 fresh 时 p50 取较低价。
- 前端：`npm run build` 通过；`check:i18n` 三语 key 一致。`vue-tsc --noEmit` 启动即崩（vue-tsc 1.8.27 + TypeScript 5.9.3 的已知补丁失配 `Search string not found`，**git stash 对照基线同样失败**，属既有环境问题、与本次改动无关），类型层面以 vite build 通过为准。
- 移动端：arb 仅改文案值、key 不变，无需重新 gen-l10n；接口响应字段结构不变，repository/canvas 无需改动。

## 遗留说明

- 热力图与概览的**基准**差异是设计取舍：商家层面无法计算逐商品比率，故热力图保留「全图中位数=100」。若未来要让两处可直接对比，需在热力图引入「第一个选中地区的商家中位价」作基准（后端已具备 `compare_items[0]` 上下文，改动集中在 buckets 计算处）。
- 分位着色「必有红档」的观感属分位制固有特性，文案已说明；如需绝对阈值分档（如指数 >120 才红）需另定业务规则。
