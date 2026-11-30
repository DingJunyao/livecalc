// image_url.dart — 图片地址统一解析（对齐 web 端 utils/image.ts 的 resolveImageUrl）。
//
// 后端图片值有四种形态，按优先级解析：
// 1. http(s) 绝对 URL（S3 / 外链）—— 原样返回；
// 2. `/api/v1/static/images/...` 或 `/static/images/...`（旧格式）—— 剥前缀后
//    走动态图片端点 `/api/v1/images/<key>`；
// 3. `/api/v1/images/<key>`（已是端点路径）—— 拼 baseUrl 即用；
// 4. 其它（storage key，如 `avatars/x.jpg`、`recipes/y.jpg`）—— 转成
//    `/api/v1/images/<key>`（逐段 URL 编码，兼容中文/空格）。
//
// 为什么必须统一：web 端早就用 resolveImageUrl 处理旧格式与绝对 URL，而移动端
// 头像曾直接 `'$base/api/v1/images/$avatar'` 拼接——旧库里的 `/static/images/...`
// 会被拼成 `/api/v1/images//static/images/...` → 404，表现为「web 能看到图、
// App 看不到」。所有图片入口一律用本函数，避免两端再次漂移。

import '../../core/api/api_client.dart';

/// 把后端返回的图片值（绝对 URL / 旧格式路径 / storage key）解析为可直接加载的 URL。
String resolveImageUrl(String? raw) {
  final key = (raw ?? '').trim();
  if (key.isEmpty) return '';
  if (key.startsWith('http://') || key.startsWith('https://')) return key;

  final base = ApiClient.instance.baseUrl;

  // 已经是动态图片端点路径
  if (key.startsWith('/api/v1/images/')) {
    return base.isEmpty ? key : '$base$key';
  }
  // 静态挂载路径（当前后端直出，无需重定向）
  if (key.startsWith('/api/v1/static/images/')) {
    return base.isEmpty ? key : '$base$key';
  }
  // 旧格式 /static/images/... → 提取 key 走动态端点
  var storageKey = key;
  if (storageKey.startsWith('/static/images/')) {
    storageKey = storageKey.substring('/static/images/'.length);
  } else if (storageKey.startsWith('/')) {
    storageKey = storageKey.substring(1);
  }

  final encoded = storageKey.split('/').map(Uri.encodeComponent).join('/');
  final path = '/api/v1/images/$encoded';
  return base.isEmpty ? path : '$base$path';
}
