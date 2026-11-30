import 'package:flutter_test/flutter_test.dart';

import 'package:com_a4ding_livecalc/shared/utils/image_url.dart';

/// resolveImageUrl 必须与 web 端 utils/image.ts 的解析规则一致：
/// 绝对 URL 原样、旧格式 `/static/images/` 剥前缀、端点路径直拼、storage key 转端点。
/// 头像「web 能看到、App 看不到」的根因就是移动端少了这层归一化。
void main() {
  // 测试环境没有设置服务器地址 → baseUrl 为空串，返回值是相对端点路径，
  // 便于断言路径形态（真实运行时前缀由 ApiClient 提供）。
  tearDown(() {});

  test('绝对 URL 原样返回', () {
    expect(resolveImageUrl('https://cdn.example.com/a.jpg'),
        'https://cdn.example.com/a.jpg');
    expect(resolveImageUrl('http://cdn.example.com/a.jpg'),
        'http://cdn.example.com/a.jpg');
  });

  test('旧格式 /static/images/ 剥前缀走动态端点', () {
    expect(resolveImageUrl('/static/images/avatars/x.jpg'),
        '/api/v1/images/avatars/x.jpg');
    expect(resolveImageUrl('/static/images/recipes/上汤娃娃菜_0.png'),
        '/api/v1/images/recipes/%E4%B8%8A%E6%B1%A4%E5%A8%83%E5%A8%83%E8%8F%9C_0.png');
  });

  test('已是端点路径只补 baseUrl（空 base 时原样）', () {
    expect(resolveImageUrl('/api/v1/images/avatars/x.jpg'),
        '/api/v1/images/avatars/x.jpg');
    expect(resolveImageUrl('/api/v1/static/images/avatars/x.jpg'),
        '/api/v1/static/images/avatars/x.jpg');
  });

  test('storage key 转动态端点并逐段编码', () {
    expect(resolveImageUrl('avatars/x.jpg'), '/api/v1/images/avatars/x.jpg');
    expect(resolveImageUrl('recipes/a b.png'),
        '/api/v1/images/recipes/a%20b.png');
  });

  test('空值返回空串，开头多斜杠归一', () {
    expect(resolveImageUrl(null), '');
    expect(resolveImageUrl('   '), '');
    expect(resolveImageUrl('/avatars/x.jpg'), '/api/v1/images/avatars/x.jpg');
  });
}
