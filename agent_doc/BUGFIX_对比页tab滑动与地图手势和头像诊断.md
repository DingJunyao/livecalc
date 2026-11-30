# 移动端实测：对比页 tab/地图/概览趋势/底部弹层 + 头像诊断（两轮）

日期：2026-11-29。移动端实测反馈问题，分两轮处理。

## 头像不显示：服务端链路实测全通（第一轮诊断有误，本轮更正）

### 第一轮的误判（当时记录在案，已废弃）

第一轮探查 OSS 用了 `lc/images/avatars/<key>` 路径 → 全 404 → 误判「迁移丢文件 +
`s3_url_suffix` 应为 `?imageslim`」。**这是错的**。

### 更正后的结论（用后端自己的代码实拼 URL 后确认）

- `s3.py url_for` 的真实布局是 `{custom_domain}/{base_path}/{key}{url_suffix}`
  = `https://static.a4ding.com/lc/avatars/<key>/imageslim`——**没有 `images/` 段**；
- 按此路径实测：新旧头像 key（`044be4b3…` 与重传后的 `4ba63800…`）**都返回 200**，
  菜谱图同样能通；`S3Backend.exists()` 亦 True。bucket/凭证/文件全部正常；
- **`/imageslim` 后缀是有效的**：阿里云 OSS 的图片样式（分隔符配置为 `/`），
  返回压缩 webp；`?imageslim` 直通原图也 200。管理端存储配置**不需要改**；
- 完整链路（App → `/api/v1/images/avatars/<key>` 307 → OSS 200 webp）在本机逐跳验证通过；
  移动端代码无误（上传后有 `refreshUser()`；`User.avatarUrl` 拼 baseUrl 正确）。

### 用户侧仍不显示时的排查顺序

1. **关于页看「服务器」URL**——App 连的必须是重传头像的那台后端
   （本机 DB 的 avatar key 已更新，若 App 连的是别的服务器则无关）；
2. 重传走的是 web 的话，App 会话还是旧用户 → **杀进程重启 / 重新登录**；
3. 设备到 `static.a4ding.com`（公网 CNAME 至 `4ading.cn-shanghai.oss.aliyuncs.com`，
   Let's Encrypt 证书有效）的网络可达性。

## 第二轮修复（对比页三问题 + 底部弹层全量审查）

### ① 热力图：初始不缩放到全部点 + 点太小

- 根因 A：Android `MapOptions` 只有固定 `initialCenter/initialZoom`，且点集是
  **异步加载**——地图先按默认视角挂载，点到了也不 refit；iOS 无 fit API。
- 根因 B：Android 点固定 22px 尚可，iOS 用的是 **MapKit Circle（半径 800 米）**，
  米制半径随缩放变小，放大后毫无存在感。
- 修复（[heatmap_canvas.dart](../mobile/lib/features/comparison/widgets/heatmap_canvas.dart)）：
  - 两端统一固定像素点（第三轮把 36 收敛为 **24**，Android 触控区 40px）；
  - 点集签名变化（首载/切模式/换实体）→ post-frame refit：Android
    `MapController.fitCamera(CameraFit.coordinates(padding 48, maxZoom 13))`；
    iOS `moveCamera(CameraUpdate.newLatLngBounds(bounds, 48))`（单点用
    `newLatLngZoom(zoom 13)`，零面积 bounds 对 MapKit 不可靠）；
  - iOS 圆半径按当前 zoom 换算成米（`156543.03392·cos(lat)/2^zoom`），让点恒为
    `_dotPx` 视觉大小（**屏幕恒定**：缩小地图时圆在地理尺度上变大、放大时变小）；
    `onCameraMove` 只记录 zoom，`onCameraIdle` 再向原生 `getZoomLevel()` 校准确认
    后 setState 重算（程序化 fit 不一定触发 move 回调，否则 zoom 停在初始 10，
    半径会算大 2^n 倍——第三轮定位到的「圈太大」根因之一）。

### ② 概览篮子趋势「时间口径根本没用」

- 根因：`CostTrendChart` 的区间下拉靠 `onRangeChange(days)` 回调由**父级重取数据**；
  概览 tab 没接这个回调，下拉选什么都还是 30 天的 summary。
- 修复：
  - 后端 `/comparison/summary` 的 `days` 校验 `le=90 → le=365`（取数窗口本就是一年；
    web 本地 handler 的 summary clamp 同步 365）；
  - provider 增加 `summaryDays`（默认 30）+ `setSummaryDays(clamp 7..365)`，
    `loadSummary` 带 `days` 重取（summarySeq 防竞态不变）；
  - 概览 `CostTrendChart` 接 `onRangeChange → setSummaryDays`（year/all 收敛 365）。

### ③ 底部弹层：弹键盘后上沿顶出屏幕/钻进灵动岛（全量审查）

- 根因：直接 `showModalBottomSheet` 的弹层，带输入框时「标题+输入框+列表」总高
  超过键盘上方剩余空间，`Column(min)` 上沿被推出屏幕顶；`useSafeArea` 缺失时
  还会钻进刘海/灵动岛。
- 统一入口 [app_bottom_sheet.dart](../mobile/lib/shared/widgets/app_bottom_sheet.dart)：
  `showAppBottomSheet`（`useSafeArea: true` + `isScrollControlled: true` + 自动注入
  `viewInsets.bottom` 底部 padding）+ `sheetListMaxHeight(ctx, fraction)`（列表最大
  高度预留键盘，下限 140）。
- **全 App 20 处弹层全部切换**（compare×5、heatmap 点详情、5 个列表筛选 sheet、
  商品/原料详情动作菜单、壳层「更多」菜单、试算条目选择、趋势图商家多选、
  计算上下文菜单、扫码弹层）；试算条目选择弹层的 `height: 0.88×屏高` 改
  `sheetListMaxHeight(fraction: .88)`（键盘弹出后弹层收缩而非顶出）。
- 源码守卫测试 [app_bottom_sheet_guard_test.dart](../mobile/test/shared/widgets/app_bottom_sheet_guard_test.dart)：
  `lib/` 下禁止直接调 `showModalBottomSheet(`（注释剔除后扫描），仅统一入口本体豁免。

### 验证（第二轮）

- `flutter analyze`：0 error / 0 warning；
- 后端 `python -m compileall` 语法通过；comparison 测试见「记录要点」；
- 移动端全量 features/shared/core 测试：失败项均为既有基线（home_summary 字体溢出、
  merchants 3 例 apple_map、price_record_form_sheet 4 例——stash 对照复验）。

### 边界与遗留

- favorites / ingredient_hierarchy 的 TabBarView 仍保留横滑（无地图无冲突）；
- 头像最终确认依赖用户侧三步排查（见上）。

## 第三轮（2026-11-30）：头像归一化 / 圈尺寸语义 / 图表不再重置 / 地区跟随顶部

用户反馈：①移动设备访问 web 端图片正常、App 能上传却看不到 → **问题在 App**；
②热力图商家圈太大，且应「缩小时圆变大」而不是「放大时变大」；③概览图表改区间时
**有概率重置页面**；④图表地区应跟随页面顶部已选地区，**不要另外加地区筛选**。

### ① 头像：移动端缺少 URL 归一化（与 web 的关键差异）

**根因**：web 端所有图片走 `utils/image.ts` 的 `resolveImageUrl`——绝对 URL 原样、
`/static/images/...` 旧格式剥前缀、storage key 转 `/api/v1/images/<key>`；而移动端
头像直接 `'$base/api/v1/images/$avatar'` 拼接。旧库里若存的是
`/static/images/avatars/x.jpg` 或早期迁移写入的绝对 URL，App 会拼成
`/api/v1/images//static/images/...`（或 `/api/v1/images/https://...`）→ 404，
回退首字母；而 web 端同样数据正常显示。**这就是「web 正常、App 看不到」的全部原因**。

**修复**：
- 新增 [image_url.dart](../mobile/lib/shared/utils/image_url.dart) 的 `resolveImageUrl`
  （与 web 同一套四种形态规则：绝对 URL / `/api/v1/static/images/` / `/api/v1/images/` /
  旧格式与裸 key），`User.avatarUrl` 改走它；
- 顺手把菜谱三处各自实现的图片拼接（`recipe_detail._imageUrlForKey`、
  `recipe_summary._firstImageUrl`、`recipe_form_screen._fallbackImageUrl`）**全部收敛到
  同一函数**，杜绝再次漂移；
- `onForegroundImageError` 不再静默吞异常：`debugPrint('[avatar] load failed: <url> -> err')`，
  下次异常可直接从日志看到 App 实际请求的 URL（个人中心 + 编辑账户两处）；
- 单测：`test/shared/utils/image_url_test.dart`（5 例）+ `user_test` 增补旧格式/绝对
  URL 两例。

> 服务端链路已逐跳复验（prod `https://livecalc.home.a4ding.com` → 307 →
> `https://static.a4ding.com/lc/avatars/<key>/imageslim` → 200 image/webp；
> Dart UA / 无 UA / 浏览器 UA 全部 200），因此排除服务端与网络。

### ② 热力图圆圈尺寸语义（屏幕恒定，且收敛基准）

- 「缩小的时候放大圆圈」= **屏幕恒定尺寸**：半径（米）随 zoom 减小而增大；
  原实现 iOS 用固定 800m、Android 用固定 22px，前者在放大地图时肉眼变大；
- 本轮把 `_dotPx` 从 36 收到 **24**（web 端 circleMarker radius 9 的两倍多），
  Android 用 `_hitPx = 40` 的透明触控区包住视觉点，缩小不牺牲可点性；
- 修 `_appleZoom` 失真：`onCameraIdle` 时用 `controller.getZoomLevel()` 向原生校准
  （程序化 `moveCamera` fit 不保证触发 `onCameraMove`，zoom 停在初始 10 会让半径
  大 2^n 倍——这正是「圈太大」的直接原因），fit 完成后也主动同步一次。

### ③ 概览图表改区间「重置页面」

**根因**：`loadSummary` 期间 `loadingSummary = true`，概览把整块内容替换成
`CircularProgressIndicator` → 图表被卸载重建（区间下拉回跳默认 30 天、列表滚动位
丢失），用户感知为「页面被重置」，而且因为请求快慢不同，表现为「有概率」。

**修复**：
- 只有「还没有任何数据」时才整块显示 spinner；切换口径/下拉刷新时保留现有内容，
  用图表自身的顶部细进度条（`CostTrendChart.loading`）提示刷新中；
- `CostTrendChart` 新增 `initialRangeDays`，父组件持有口径（`state.summaryDays`）时
  下拉按它初始化，即使组件被重建也不回跳；
- 概览图传 `loading: state.loadingSummary`。

### ④ 图表地区改为跟随顶部已选地区

- `CostTrendChart` 新增 `showSeriesSelector`（默认 true）。对比页概览传 **false**：
  不显示「综合 / 按地区」切换与地区多选弹层，序列集合直接就是页面顶部地区选择器的
  结果（`summary.regions`）；地区增删时 `didUpdateWidget` 自动全选跟随。
- 「按商家」模式下的多选（商家详情/原料详情）保持原样，不受影响。

### 验证（第三轮）

- `flutter analyze`：0 error / 0 warning；
- `flutter test test/features/recipes test/features/comparison test/shared/utils
  test/features/auth` 全过（除 price_record_form_sheet 6 例既有基线）；
- 服务端图片链路三 UA 实测 200（见上）。

## 第四轮（2026-11-30 真机实测）：iOS 标记改屏幕位图 / 年视图可诊断 / 头像真机探针

用户反馈（真机）：①头像**真机仍不显示、模拟器正常**；②图表选「年」视图无反应；
③热力图「缩小时看不到圆、放大时圆又太大」。

### ① 头像：真机测试尝试与结论

**做法**：写了临时入口 `lib/main_probe.dart`（用完即删），在真机 `ding- iPhone
(iOS 27.3，无线连接)` 上用**与 App 完全相同的图片栈**（`NetworkImage` → `dart:io
HttpClient` → Flutter 解码器）加载同一 URL，分四步输出 `api-http` / `oss-http` /
`api-image` / `oss-image`，用来把「设备网络 / TLS / 解码 / App 代码」拆开。

**第一次尝试**：Xcode 构建与安装成功（`Installing and launching... 108.6s`），但 **Dart
VM Service 连不上**，`flutter run` 挂在 attach，`debugPrint` 拿不到；且 iOS 14+ 的
debug 构建不允许脱离工具单独启动（`Cannot create a FlutterEngine instance in debug
mode without Flutter tooling or Xcode`）。

**第二次（成功拿到证据）**：改用 **profile 构建**（可从桌面直接启动），并让探针把结果
写到 App 沙盒 `Documents/probe_result.txt`，再用
`xcrun devicectl device copy from --domain-type appDataContainer` 拷出——绕开 VM Service。
真机（`ding- iPhone`，iOS 27.3，Dart 3.14.0 ios_arm64）实测结果：

```
api-http  status=200 type=image/webp bytes=44898 redirects=1
oss-http  status=200 type=image/webp bytes=44898 redirects=0
api-image decoded 360x360
oss-image decoded 360x360
```

**结论**：真机上的「网络 → 307 重定向 → OSS → WebP 解码」全链路都正常（`redirects=1`
说明 dart:io 确实跟随了 307，且解码成功 360×360）。**头像不显示不是设备网络/解码问题**，
只剩 App 侧的 URL 值/会话状态。因此本轮最终改动：
- `resolveImageUrl` 与 web 对齐（旧格式/绝对 URL/storage key 四种形态）——覆盖「真机上
  装的旧包没有归一化」这一最可能原因；
- 失败时 `NetworkImage(url).evict()` 清掉 imageCache 里的失败项，避免同一 URL 在网络/服务
  恢复后仍不重试（真机排查时的隐藏坑）；
- `debugPrint('[avatar] load failed: <url> -> err')` 保留，作为下次定位的一手信息。

**真机已装最新 profile 构建**（`flutter build ios --profile` + `devicectl install`），
可直接从桌面打开验证（`debugPrint` 仍输出，可用 `log stream --predicate 'process == "Runner"'`
查看）。

### ② 热力图：iOS 改屏幕固定像素位图标记（彻底去掉 zoom 换算）

第一轮的米制 `Circle` 会随缩放变化（缩小看不见、放大过大，正是用户描述）；
第二/三轮的「按 zoom 换算米」依赖 `onCameraMove` / `getZoomLevel` 回调，真机上
这两个回调不可靠（程序化 fit 不一定触发；`getZoomLevel` 在插件里可能未落地），
所以换算基准一直停在初始 zoom，表现为「怎么都不对」。

本轮直接换掉渲染方式：iOS 用 **`Annotation` + 运行时生成的位图图标**
（`ui.PictureRecorder` 画 24dp 圆点 + 1.5dp 白边 → PNG → `BitmapDescriptor.fromBytes`，
按「分档色 + dpr」缓存）。MapKit 的 annotation 图标是**屏幕固定像素**，天然满足
「缩放时大小不变」，不再有任何 zoom 依赖；点按仍走 `onTap`。
两端同时补了审图号角标 `MapAttribution`（iOS 传 `apple`、Android 传当前瓦底层 id）。

### ③ 年视图无反应：区分「客户端没接」与「服务端拒绝」

- 上一版客户端已经接上 `onRangeChange → setSummaryDays`；若后端仍是旧版本
  （`/comparison/summary` 的 `days` 上限 `le=90`），请求 365 会 422 →
  `loadSummary` 捕获后静默保留旧数据 → 用户看到「选了没反应」。
- 本轮把失败**显式化**：概览在 `summaryError != null` 时显示红色错误行；
  `setSummaryDays` 请求失败时**回退到上一次有效口径**；图表 `didUpdateWidget`
  按父级口径同步下拉，避免「下拉显示年、数据还是 30 天」的错位。
- **后端需部署** `backend/app/api/comparison.py` 的 `le=365` 改动（本仓库已改，
  线上 `livecalc.home.a4ding.com` 若未更新，年视图会显示错误提示而不是无反应）。

### ⑤ iOS 热力图坐标偏移（第四轮补）

用户实测：热力图商家点在 iOS 上整体偏移（约 500m 量级）。根因与商家地图同一个：
数据库存 **WGS84**，而中国区底图是 **GCJ02**——商家地图在传给 MapKit 前统一做
`wgs84ToGcj02`（`apple_merchant_map.dart` / `apple_map_picker.dart` 的
`_appleNeedsGcj02 = true`），**热力图此前直接画原始坐标**，所以偏移。

修复（[heatmap_canvas.dart](../mobile/lib/features/comparison/widgets/heatmap_canvas.dart)）：
- 新增 `_display(lat, lng)`：中国区内 WGS84→GCJ02，境外原样
  （`wgs84ToGcj02` 自带 `isChinaGcj02Area` 判断，境外坐标不会被动）；
- 口径判定：**iOS 恒换算**（Apple 地图中国区数据为 GCJ02，与商家地图常量一致）；
  **Android 按当前瓦片层的 `gcj02` 标志**（高德/腾讯 true，OSM/天地图 false）；
- 所有出口统一过该函数：初始中心、annotation 坐标、flutter_map marker、fit bounds
  （fit 用换算后的坐标算包围盒，避免中心偏移）；坐标口径参与 refit 签名，
  切底图/切平台会重新 fit。
