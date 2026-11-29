import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 源码守卫：保证对比页的 TabBarView 禁用横滑切换。
///
/// 热力图 tab 内嵌地图：TabBarView 的横向拖拽识别器会抢走地图手势，
/// 表现为地图拖不动、双指缩不了放。子 tab 只允许点击切换（与 web v-tabs 一致）。
/// 若未来改为允许滑动，必须先解决地图手势竞争（如按 tab 条件启用 physics）。
void main() {
  test('compare_screen TabBarView 必须设置 NeverScrollableScrollPhysics', () {
    final src = File('lib/features/comparison/screens/compare_screen.dart')
        .readAsStringSync();

    final idx = src.indexOf('TabBarView(');
    expect(idx, greaterThan(0), reason: '找不到 TabBarView(');

    // 截取 TabBarView 参数块（到 children: 之前），physics 必须落在其中
    final chunk = src.substring(idx, src.indexOf('children:', idx));
    expect(chunk, contains('NeverScrollableScrollPhysics'),
        reason: '对比页子 tab 禁用横滑切换被移除——地图手势会被 TabBarView 抢走，'
            '详见 compare_screen.dart 内注释');
  });
}
