# 移动端实测三问题：头像不显示 / 对比页子 tab 滑动 / 地图无法缩放

日期：2026-11-29。移动端实测反馈三个问题，逐一定位如下。

## 问题一：个人中心展示不出头像（服务端问题，非移动端代码）

### 排查链路（数据流全链路核对）

1. 移动端 [profile_screen.dart](../mobile/lib/features/profile/screens/profile_screen.dart) 用
   `CircleAvatar(foregroundImage: NetworkImage(user.avatarUrl!))`，
   `avatarUrl` 由 [user.dart](../mobile/lib/features/auth/models/user.dart) 拼
   `${baseUrl}/api/v1/images/$avatar`，加载失败静默回退首字母（`onForegroundImageError`）。
2. 后端 `/api/v1/images/{key:path}`（main.py）固定 307 重定向到
   `storage.url_for(key)`；S3 + custom_domain 时拼
   `https://static.a4ding.com/<base_path>/images/<key><url_suffix>`。
3. 实测（curl + OSS 凭证只读探查，开发库 storage_configurations）：
   - admin 的 `users.avatar = avatars/044be4b3750541eb87ebbdd49fd07747.jpg`；
   - 本机 `backend/static/images/` 为空（Windows→Mac 迁移只带了 DB，没带已上传文件）；
   - OSS 直连 `https://static.a4ding.com/lc/images/avatars/044be4b3….jpg` 各变体全部 404，
     菜谱图同样 404； boto3 `head_bucket('4ading')` 也 404（凭证/桶已失效或迁移过）；
   - **配置层还有一处坑**：`s3_url_suffix` 存的是 `/imageslim`（应为 `?imageslim`），
     `url_for` 直接字符串拼接 → 即使文件存在，最终 URL 也会 404（path 后缀而非 query）。

### 结论

头像文件在当前存储后端（S3）上不存在 + `s3_url_suffix` 配置错误，**任何端（web 同走
`/api/v1/images/`）都加载不出来**，不是移动端代码问题。移动端回退首字母是预期行为。

### 处理（需要用户操作，勿直接改库）

1. 管理端 → 存储配置向导：把「网址后缀」从 `/imageslim` 改成 `?imageslim`（或清空）；
2. App「编辑账户 → 更换头像」重新上传一次（写入当前 S3 并刷新 `users.avatar` key）。

## 问题二：对比页子 tab 不应滑动切换 + 问题三：热力图地图无法缩放

两个症状同根因，一次修复。

### 根因

- [compare_screen.dart](../mobile/lib/features/comparison/screens/compare_screen.dart) 的
  `TabBarView` 未设 physics，默认横滑切换：热力图 tab 内嵌地图时，
  TabBarView 的横向拖拽识别器抢走地图的单指拖动（变成切 tab）与双指缩放（竞技场落败）。
- iOS 侧（apple_maps_flutter 平台视图）还有第二层：[heatmap_canvas.dart](../mobile/lib/features/comparison/widgets/heatmap_canvas.dart)
  的 `AppleMap` **没有设置 `gestureRecognizers`**，在 ListView / TabBarView 等滚动容器内
  手势竞技场被父级消费。商家地图（apple_merchant_map / apple_map_picker）早已用
  `EagerGestureRecognizer` 解决同一问题，热力图画布漏了这套手法。

### 修复

1. `compare_screen.dart`：`TabBarView(physics: NeverScrollableScrollPhysics())`，
   子 tab 仅点击切换（与 web v-tabs 一致）；
2. `heatmap_canvas.dart`：补 `gestureRecognizers: {Factory(EagerGestureRecognizer())}`
   （与商家地图同手法、同注释）。

### 守卫

新增源码守卫测试 [compare_screen_tab_physics_guard_test.dart](../mobile/test/features/comparison/compare_screen_tab_physics_guard_test.dart)：
TabBarView 参数块内必须含 `NeverScrollableScrollPhysics`，防横滑回归。

### 验证

- `flutter analyze`：0 error / 0 warning（顺手清掉 8 处存量 warning：7 个未使用的
  `shell_chrome` import、1 个 unnecessary cast、1 个测试未引用元素 `_mockDuoLayout`）；
- `flutter test test/features/comparison/ test/core/layout/ test/core/router/`：123 例全过；
- merchants 3 例 apple_map 失败为既有基线（stash 对照复验，与本改动无关）。

### 边界与遗留

- favorites / ingredient_hierarchy 两个页面的 TabBarView 仍保留横滑（无地图，手势无冲突）；
  用户若定调「全 App 子 tab 一律不滑动」，再统一改。
- 对比页热力图地图开启 eager 手势后，地图区域内无法用触摸滚动页面（与商家地图行为一致）。
- 服务端存储修复（后缀配置 + 重传头像）完成后，菜谱图等 `/api/v1/images/` 图片一并恢复。
