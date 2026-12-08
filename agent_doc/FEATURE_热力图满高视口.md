# FEATURE: 对比页热力图满高到页面底端（2026-12-08，web）

## 问题

对比页（/compare）「热力图」tab 的地图高度固定 420px，在常见桌面上方留下一大片空白，用户反馈「地图太窄了，应该到页面底端」。

## 方案

- `frontend/src/components/compare/HeatMapCanvas.vue`
  - 新增 `fill` prop（默认 false，不影响其他使用处——目前仅对比页使用）。
  - fill 模式：挂载时量测 `mapEl.getBoundingClientRect().top`，高度 = `window.innerHeight - top`，clamp [300, innerHeight]（min 保证矮横屏可用，max 防止页面滚过后地图超出视口）。
  - `window resize` 时重测；高度变化则 `map.invalidateSize()` + `renderMarkers()`（后者自带 fitBounds，重新适配新画布）。
  - 量测放在 `loadMapConfig()` 之前、`initMap()` 之前执行，地图按最终高度初始化；resize 监听在 `onBeforeUnmount` 移除。
- `frontend/src/views/compare/CompareView.vue`（热力图 tab）
  - 传 `fill`；地图下方的篮子说明（`compare.basketNote`）改为绝对定位叠放在地图左下角（右下角已是分档图例），否则会被满高地图顶出首屏。
  - 样式与图例一致（白色半透明圆角卡片），`inset-inline-start` 兼容 RTL，`pointer-events: none` 不挡地图手势；loading spinner 分支保持原样（短暂过渡态）。

## 细节

- 不用纯 CSS `calc(100vh - Xpx)`：上方过滤卡在移动端会换行、高度不定，JS 量测更稳。
- `v-tabs-window` 切换是横向滑动过渡，不影响量测的纵向值。
- **首轮实测修正（滚动条 32px）**：容器 `pb-8` 垫在满高地图下方把文档顶出滚动条 → 先用负 margin -32px 抵消。
- **二轮实测修正（滚动条 48px，根因）**：量测用 `rect.top`（视口相对值），从别的 tab 切过来时页面带着 ~48px 遗留滚动位 → 可用高度被量大 48px。三点重构：
  1. 量测改**文档坐标** `rect.top + window.scrollY`，与切换时滚动位无关；
  2. 弃用负 margin hack（还有被 `.v-window` 的 `overflow: hidden` 裁掉地图底部 32px 的风险），改 CompareView 在 heatmap tab 激活时给容器加 `compare-heatmap-active` 类直接去掉 `pb-8`（`.pb-8` 自带 `!important`，用 `.v-container.compare-heatmap-active` 更高优先级 + `!important` 覆盖）；
  3. **溢出自校正**：应用高度后 `nextTick` 检查 `scrollHeight - innerHeight`，仍溢出则按差值收缩并 `invalidateSize()` + `renderMarkers()`（宁可底边留缝不出滚动条）；矮视口 clamp 到 300px 时跳过校正（本来就该滚）。
- 地图高度贴底后文档高度恰好等于视口 → 浏览器把遗留滚动位自动钳到 0，无需手动 scrollTo。
- 高度量测 `Math.floor`：宁可少 1px，不要半像素溢出。
- 无新增 i18n 键（复用 `compare.basketNote`）。

## 验证

- `npm run build` ✓、`check:i18n` ✓（无新增键）。
- 未做浏览器实测（需登录态数据）；建议在已登录会话中打开 /compare：先在「原料·商品」tab 滚到页面中部再切到热力图，确认无滚动条、地图底边贴视口底、缩放窗口后跟随、左下篮子说明与右下图例不重叠。
