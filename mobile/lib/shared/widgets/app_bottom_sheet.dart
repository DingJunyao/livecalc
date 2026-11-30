// app_bottom_sheet.dart — 全 App 统一的底部弹层入口。
//
// 为什么必须有统一入口：直接用 showModalBottomSheet 时，带输入框的弹层在键盘
// 弹出后，「标题 + 输入框 + 列表」总高超过键盘上方的剩余空间，Column(min) 的
// 上沿被顶出屏幕——在刘海 / 灵动岛机型上钻进状态栏，顶部的输入框和关闭按钮点
// 不到（实测对比页地区选择弹层）。统一在这里处理三件事：
//
// 1. useSafeArea: true —— 弹层整体限制在安全区内，顶沿永不钻进刘海 / 状态栏；
// 2. isScrollControlled: true —— 键盘弹出后允许弹层占满剩余高度；
// 3. 自动注入 viewInsets.bottom 底部 padding —— 内容贴着键盘上沿，而不是被
//    键盘盖住或总高超出屏幕。
//
// 弹层内的滚动列表配套用 [sheetListMaxHeight] 取最大高度（预留键盘高度），
// 否则「标题+输入框+列表」总高仍会超过可用空间。

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 全 App 底部弹层统一入口（带输入框的弹层在键盘弹出后顶沿不再出屏/钻进灵动岛）。
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  ShapeBorder? shape,
  Color? backgroundColor,
  BoxConstraints? constraints,
  bool isDismissible = true,
  bool enableDrag = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useRootNavigator = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    shape: shape,
    backgroundColor: backgroundColor,
    constraints: constraints,
    barrierColor: barrierColor,
    barrierLabel: barrierLabel,
    useRootNavigator: useRootNavigator,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: builder(ctx),
    ),
  );
}

/// 弹层内滚动列表的最大高度：预留键盘高度（默认占屏高的一半）。
///
/// 键盘弹出后可用高度减少，固定 fraction 的 maxHeight 会让总高超出，
/// 弹层上沿被顶出安全区。这里把键盘高度从配额里扣掉（下限 140）。
double sheetListMaxHeight(BuildContext context, {double fraction = 0.5}) {
  final size = MediaQuery.sizeOf(context);
  final insets = MediaQuery.viewInsetsOf(context).bottom;
  final quota = size.height * fraction;
  return math.max(140.0, math.min(quota, quota - insets));
}
