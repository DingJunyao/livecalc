import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 源码守卫：底部弹层必须走统一入口 `showAppBottomSheet`。
///
/// 直接用 `showModalBottomSheet` 的弹层在键盘弹出后会把上沿顶出屏幕
/// （刘海/灵动岛机型钻进状态栏，顶部输入框点不到）。统一入口处理
/// useSafeArea + isScrollControlled + viewInsets 底部 padding。
/// 仅 `app_bottom_sheet.dart` 本体允许出现 `showModalBottomSheet(`。
void main() {
  final libDir = Directory('lib');

  test('lib 下禁止直接调用 showModalBottomSheet（一律走 showAppBottomSheet）', () {
    final offenders = <String>[];
    for (final f in libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'))) {
      final src = f.readAsStringSync();
      // 去掉行注释与块注释，避免文档示例误报
      final code = src
          .replaceAll(RegExp(r'//.*$', multiLine: true), '')
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
      if (code.contains('showModalBottomSheet(') &&
          !f.path.endsWith('app_bottom_sheet.dart')) {
        offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty,
        reason: '底部弹层必须走统一入口 showAppBottomSheet'
            '（useSafeArea + 键盘 insets 处理），违规文件：$offenders');
  });
}
