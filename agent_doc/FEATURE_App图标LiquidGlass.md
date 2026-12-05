# iOS App 图标（Icon Composer / Liquid Glass）

日期：2026-12-03

## 结论

可以使用 Icon Composer 生成符合苹果要求的 iOS 图标。`.icon` 不是二进制文件，而是一个目录包（`icon.json` + `Assets/`），因此可以在仓库里以纯文本方式维护、用脚本生成、用命令行渲染验证。

## 产物位置

- `mobile/ios/Runner/AppIcon.icon/icon.json`
- `mobile/ios/Runner/AppIcon.icon/Assets/Glyph.svg`

`Glyph.svg` 是从 `frontend/public/logo.svg` 提取的白色「生」字形：去掉绿色背景矩形，保留 1024×1024 画布与全部白形状坐标（原坐标原样复制，字形本身居中）。

`icon.json` 结构：

- 背景：`fill.automatic-gradient` = `extended-srgb:0.33333,0.54510,0.18431,1.0`（即 `#558B2F`，由系统生成渐变）
- 前景：单个组 `Glyph` + 单个层 `Glyph`，引用 `Glyph.svg`
- `supported-platforms.squares = ["iOS"]`

不导出圆角/圆形蒙版，系统会自动裁切；背景铺满画布，扁平化后 1024 图标无透明。

## 工程接入

- `Runner.xcodeproj/project.pbxproj`
  - 新增 `PBXFileReference`：`lastKnownFileType = folder.iconcomposer.icon`，`path = AppIcon.icon`
  - 加入 `Runner` 组与 `Resources` 构建阶段
  - `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon` 原本已存在，沿用
- 删除 `Assets.xcassets/AppIcon.appiconset`（旧 PNG 尺寸集）
- 要求 Xcode 26+：本机 Xcode 27.2、CI `xcode-27` 均满足

## 验证结果

- `flutter build ios --no-codesign --release` 构建通过
- `Runner.app/Assets.car`：`AppIcon` 含 3 套 1024×1024（Light / Dark / Tinted）× phone/pad
- 旧系统兜底自动生成：`AppIcon60x60@2x.png`（120）、`AppIcon76x76@2x~ipad.png`（152），`hasAlpha = no`
- `Info.plist` 的 `CFBundleIcons` / `CFBundleIcons~ipad` 指向 `AppIcon`

## 外观行为（实测）

- Light：品牌绿底 + 白字形，玻璃高光、投影由系统生成
- Dark：中性白/灰色图层会被自动映射为品牌绿，背景自动变为近黑（Icon Composer 的自动深色适配）
- Tinted：跟随系统色调（预览默认偏紫）
- 画布不预置圆角，符合 HIG/App Store 对图标的要求

## 如何微调

- 图形界面：`open -a "Icon Composer" mobile/ios/Runner/AppIcon.icon`
- 命令行渲染预览：

```bash
ICT="/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool"
"$ICT" mobile/ios/Runner/AppIcon.icon --export-image --output-file /tmp/icon.png \
  --platform iOS --rendition Default --width 1024 --height 1024 --scale 1
```

`--rendition` 可用：`Default`、`Dark`、`TintedLight`、`TintedDark`。

## 格式注意

- 资源必须放在包内 `Assets/` 子目录（放包根目录时 `ictool` 不报错但图层不渲染）
- 每个 layer 必须有 `name`
- 目录名必须与 `ASSETCATALOG_COMPILER_APPICON_NAME` 一致（`AppIcon.icon` ↔ `AppIcon`）
- 本机 Xcode 27.2 实测：图标级 `fill-specializations` 与图层级 `fill-specializations` 会被忽略，深色/单色外观由自动适配生成；如需强制指定，建议在 Icon Composer 界面里改并保存
- 单独验证编译：`actool AppIcon.icon --compile out --platform iphoneos --minimum-deployment-target 15.0 --app-icon AppIcon --target-device iphone --target-device ipad`
