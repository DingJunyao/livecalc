# BUGFIX: 移动端粘贴导入「手动匹配填错后无法修改」

- **日期**：2026-12-05
- **分支**：`master`（移动端）
- **端**：mobile（web 端行为正确，作为对齐基准）

## 现象

移动端「记价 → 粘贴导入」（`PasteImportScreen`）中，对匹配不上的条目手动匹配（关联已有商品 / 创建同名 / 关联原料）时，一旦选错就没有机会修改——行进入 `matched` 状态后，商品名不可再点击展开。

## 根因

移动端折叠行的点击被限定为只有 `unmatched` 状态可展开：

```dart
// 旧实现（paste_import_screen.dart _buildRow）
InkWell(
  onTap: row.status == _RowStatus.unmatched
      ? () => _openEditor(row)
      : null,   // ← matched 行（含自动匹配）恒不可展开
```

而 web 端 `PasteImportDialog.vue` 的 `openEditor(row)` **无状态限制**——所有非 `invalid` 行都可点击展开重选（含自动匹配命中的行），折叠行一律带 `mdi-chevron-down` 提示可点。移动端移植时收紧了条件，导致「填错无法改」。

## 修复

`_buildRow`（`mobile/lib/features/prices/screens/paste_import_screen.dart`）：

- `InkWell.onTap` 恒为 `_openEditor(row)`（该分支只在 matched/unmatched 时渲染，invalid 走另一分支不受影响）；
- 折叠行的展开箭头（`Icons.expand_more`）改为 matched/unmatched 都显示，与 web 一致。

重新展开后的三个分支（`_chooseExisting` / `_chooseNewSame` / `_chooseAttach`）本就会整体覆写 `productId` / `ingredientId` / `mode`，取消（`_cancelEdit`）保留原匹配，无需额外状态处理。展开态搜索框仍保持「从空白开始搜索、不预填商品名」的移动端既有取舍（避免误关联同名商品）。

## 验证

- `mobile/test/features/prices/screens/paste_import_screen_test.dart` 新增「matched 行可重新匹配：取消保留原商品，改绑后按新商品导入」：自动匹配命中 → 点击展开 → 取消（保留原匹配、导入按钮仍在）→ 再展开改绑 id=9 → 导入断言 `product_id=9`、别名按改绑后商品加。
- 全文件 11/11 通过；`flutter analyze` 0 error（仅存量 `material.dart` deprecation info）。

## 经验

1. **移植 web 功能时行为差异要逐字 diff**：同一状态机在两端各自演化，「哪行可展开」这种交互细节最容易走样；对齐类需求先并排读两端的判定条件。
2. **不可逆操作要有出口**：列表行的「已处理」状态若是可修正的（改绑、重选），就不能把入口焊死在「未处理」状态上；web 端无此限制即是活文档。
