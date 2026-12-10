# BUGFIX: 保存按钮位置 Duo 提示在非 Duo 设备上误显示

- **日期**：2026-12-10
- **分支**：`master`（移动端）
- **端**：mobile

## 现象

非 iPhone Duo 设备（普通 iPhone 真机）打开「个人中心 → 保存按钮位置」对话框时，也显示「如果显示了侧边栏，则无论选哪项，保存按钮都固定在侧边栏上部分」提示。这句提示只对 Duo 的尾缘竖条成立（竖条工具栏机制会把保存按钮收进竖条），普通 iPhone 没有侧边栏，提示纯属误导。

## 根因

提示是 Duo 适配**第十八轮**加的（`saveButtonPositionDuoRailNote` 三语），当时的 Duo 判定：

```dart
// profile_screen.dart _showSaveButtonPositionDialog（旧实现）
final duoInfo = DuoLayoutScope.infoOf(context);
final isDuo = duoInfo != null &&
    (duoInfo.hasDuoCluster || duoInfo.edge != VerticalBarEdge.unspecified);
```

**第二十二轮**才在真机 iPhone 13 Pro 上发现「普通 iPhone 真机上报的遮挡区形态不可靠」，给壳层所有 Duo 决策补了 `isFoldableScreenShape`（短边/长边 ≥0.6 才算折叠屏）这道**设备形态闸门**（普通 iPhone 约 0.46）。但这个对话框是第十八轮的产物，漏了同步：

- **信号过滤**（`DuoLayoutInfo.clusters` 的几何过滤：贴侧边 + 靠上下角 + 非整宽/整高）只能挡住「整条状态栏」这类模拟器形态；
- 真机可能上报**角状遮挡区**（如 iPhone 18 Pro 尺寸 402×874 上报右上 144×82）——它恰好满足全部几何特征、能通过簇过滤 → `hasDuoCluster` 误真 → 提示照显。

壳层的 `_isDuo` = 比例闸门 +（`_seenDuo` || 信号），唯独这个对话框只抄了信号一半。

## 修复

`mobile/lib/features/profile/screens/profile_screen.dart` `_showSaveButtonPositionDialog`：

```dart
final isDuo = duoInfo != null &&
    isFoldableScreenShape(MediaQuery.sizeOf(context)) &&   // 新增：设备形态闸门
    (duoInfo.hasDuoCluster || duoInfo.edge != VerticalBarEdge.unspecified);
```

与壳层 `_isDuo` 同口径（壳层多一个 `_seenDuo`，用于姿态切换瞬帧兜底；对话框打开时若竖条真的在显示，scope 里的簇/侧别信息必然已就位，不依赖 `_seenDuo`）。

`isFoldableScreenShape` 定义在 `vertical_bar_edge.dart`（该文件本就导入），无需新增 import。

## 验证

`mobile/test/features/profile/screens/profile_screen_test.dart`：

- `pumpProfileWithDialog` helper 改为显式传 `DuoLayoutInfo layout` + `Size size`（设置 `tester.view` 物理尺寸），因为比例闸门读的是 MediaQuery 尺寸——旧 helper 不设尺寸（默认测试面 800×600，比例 0.75 反而像折叠屏），挡不住真机场景；
- 保留原有两例：Duo 内屏 669×951（比例 0.70 + 右上状态簇）→ 显示提示；非 Duo 整条状态栏 402×54（被簇过滤）→ 不显示；
- **新增回归**：非 Duo 真机角状遮挡区（402×874 + 右上 144×82，能过簇几何过滤）→ 靠比例闸门挡住，不显示提示。修复前该用例会失败（`hasDuoCluster` 误真）。

profile_screen_test 15/15 通过；`flutter analyze` 两个改动文件 0 error/warning（仅存量 `material.dart` deprecation info）。

## 经验

1. **后补的全局闸门要回头盘点所有既有决策点**：第二十二轮加比例闸门时只改了壳层与方向策略，第十八轮的对话框判定没被扫到。同类「Duo 判定」散落多处时，应收敛到一个公共判定（或至少全局 grep `hasDuoCluster|VerticalBarEdge` 盘点）。
2. **「是不是 Duo」要分两层**：信号过滤（这次上报的遮挡区/侧别像不像 Duo 簇）挡得住形态不像的帧，挡不住真机的巧合形态；设备形态闸门（屏幕比例）才是「这台设备到底是不是折叠屏」的稳定判据。两者缺一不可。
