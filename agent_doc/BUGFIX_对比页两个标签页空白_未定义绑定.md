# 对比页「原料·商品 / 菜谱·试算」标签页点开空白（web）

## 现象

物价对比页概览与热力图正常，「原料·商品」「菜谱·试算」两个标签页点开后整块空白（连选择卡片都不渲染）。

## 根因：模板引用了脚本里不存在的绑定（2026-11-20 引入）

提交 `31bbfd50`（实测反馈第二批·分开添加原料/商品下拉）把模板写成
`v-model="ingredientSelection.ids"` / `v-model="productSelection.ids"`，
而脚本里定义的是 **`ingredientSel` / `productSel`**（`ingredientSelection`/`productSelection` 从未存在）。

- v-model 编译产物为 `modelValue: _ctx.ingredientSelection.ids`——渲染时在 undefined 上取 `.ids`
  → `TypeError` → 该 VWindowItem 渲染失败，整块空白；
- Vuetify `VWindowItem` 内容是惰性渲染（`useLazy`：选中才挂 slot），所以错误只在**点开 tab 时**爆；
- 「菜谱·试算」模板经编译器全量核对**没有任何错误绑定**（唯一两个未知绑定就是上面两个），
  它的空白是连带：开发模式下渲染错误会中断当次调度队列的后续作业 + 错误后的 VWindow 局部状态
  不再恢复，表现为后续 tab 也不渲染，直到刷新。

### 排查方法（可复用）

用 `@vue/compiler-sfc` 以真实 script-setup `bindingMetadata` 编译模板，
凡走 `_ctx.` 的引用即「脚本里不存在的绑定」——本例修复前全模板恰好只有这两个：

```bash
node -e "…compileScript(descriptor) → compileTemplate({compilerOptions:{bindingMetadata}}) → match /_ctx\.\w+/g…"
```

## 修复

`CompareView.vue` 两处 `v-model` 改为 `ingredientSel.ids` / `productSel.ids`（与脚本
`watch([ingredientSel, productSel, regionIds])`、`mergedOptions(ingredientSel)` 等既有用法一致）。

## 验证

- 编译器复查：全模板未知绑定清零；
- `npm run build` 通过。
- 手测路径：对比页 → 「原料·商品」（应出现添加原料/商品两个下拉 + 空矩阵占位）、「菜谱·试算」
  （应出现菜谱/试算下拉 + 空矩阵占位）；刷新后两个 tab 均可正常切换。
