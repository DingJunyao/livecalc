# 对比页篮子趋势首屏空态与热力图底图切换（web）

## 现象 1：概览「篮子均价趋势」首屏不显示

对比页概览的趋势图初始为空态，手动切换一次「综合/按地区」或时间区间后才出现。

### 根因

`PriceTrendChart.vue` 的「按对比维度」模式需要默认勾选前 3 条序列（`selectedMerchantIds`），由
`watch([viewMode, () => props.comparisonSeries], ...)`（**非 immediate**）驱动。而
`CompareView.vue` 用 `v-if="summary"` 门控，summary 异步到位后才挂载图表组件——挂载那一刻
`comparisonSeries` 已经就位、`viewMode` 已是 `defaultViewMode='merchant'`，此后两者都不再变化
→ watcher **永远不触发** → 没勾选任何序列 → `visibleMerchantSeries=[]` → 空态。

- 切「综合」能显示：avg 分支直接用主序列（`chartData`），不依赖勾选；
- 切回「按地区」能显示：viewMode 变化终于触发了 watcher，补上默认勾选；
- 菜谱分析页「按地区」维度复用同一组件（同样传 `defaultViewMode='merchant'`），同 bug 一并修复。

### 修复

watcher 加 `immediate: true`（setup 时即可完成默认勾选；对其它页面的异步加载路径无影响——
初始 `comparisonSeries=[]` 时 immediate 回调走 `hasComparison=false` 早退，与原行为一致）。

## 现象 2：热力图切换不了底图

`HeatMapCanvas.vue` 的底图在 `initMap()` 里写死（`engine` prop 无人传 → 恒 OSM），组件内
没有任何切换 UI，`engine` 变化也没有 watch——热力图功能上就没有底图切换。

### 修复（HeatMapCanvas.vue）

1. **配置源**：挂载时先拉 `/merchants/map-config`（与商家地图同源：`available_maps` +
   `default_map` + 天地图 key；本地模式 proxy 已有该路由），按 `['amap','baidu','tencent',
   'tianditu','osm']` 顺序过滤出可用项，默认底图取 `default_map`；**拉取失败不出切换器**、
   保持默认底图（不擅自放开未配置的中国地图，合规上「用哪家填哪家审图号」）。
2. **切换 UI**：地图右上角 `v-btn-group`（左上角被 Leaflet 缩放控件占用；OSM 显示短标签
   'OSM'，其余用 `mapEngineNames`；可用项 ≤1 时隐藏）。
3. **切换实现**：**销毁重建整个地图实例**——百度瓦片需要 `L.CRS.Baidu`（非标准 CRS），
   在一张图上换瓦片层行不通；重建后 `renderMarkers()` 自动重新 fitBounds。
   百度 CRS 不可用时告警回退 OSM。
4. **坐标系**：商家坐标库存 WGS84，落点按 `getCoordinateSystem()` 换算（amap/tencent→
   gcj02、baidu→bd09、osm/tianditu→wgs84），与商家地图（`MerchantMapView`）同口径；
   fitBounds 同样用换算后坐标。此前热力图把 WGS84 原样画在瓦片上，一旦用中国底图会偏 ~500m，
   本修复顺带解决（此前默认 OSM 无偏移所以未暴露）。
5. 天地图带 `key` + `Normal.Annotion` 注记层（与 `TiandituEngine` 一致）；高德/腾讯瓦片无需 key。

## 验证

- `npm run build` 通过；`check:i18n` 三语 key 一致（本次无新增 key：底图名用共享 `mapEngineNames`）。
- vue-tsc 启动崩溃为既有环境问题（见 [BUGFIX_热力图整体物价口径统一.md](BUGFIX_热力图整体物价口径统一.md) 验证节），与本修复无关。
- 手测路径：对比页 → 概览（趋势图应直接显示按地区三序列 + chips）；热力图 tab 右上角切底图，
  切百度后圆点应仍落在商家真实位置（坐标已换算）。

## 边界与遗留

- 底图切换器只在「可用底图 ≥2」时出现；若管理员只启用了 OSM 则不显示（与配置一致）。
- 地图实例重建会丢当前缩放/中心，由 fitBounds 回到全部点——热力图无手动调整视角的持久需求，可接受。
- 移动端热力图有各自的底图层逻辑（flutter_map / Apple Map），不在本次范围。
