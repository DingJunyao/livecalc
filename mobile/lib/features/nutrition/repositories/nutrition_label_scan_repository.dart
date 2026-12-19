import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../models/nutrition_label_scan.dart';

/// 拍照读营养成分表（AI vision）：可用性查询 + 识别。
///
/// 识别与用量上限都在服务端（`GET/POST /nutrition/scan-label`），App 只负责拍照、
/// 压缩并把结果填进编辑器——只预填不落库，保存仍走营养编辑器原有链路。
class NutritionLabelScanRepository {
  final ApiClient _client;

  NutritionLabelScanRepository({ApiClient? client})
      : _client = client ?? ApiClient.instance;

  Future<NutritionLabelScanStatus> status() async {
    final response = await _client.dio.get('/nutrition/scan-label');
    return NutritionLabelScanStatus.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  /// 上传一张（已压缩的）营养成分表图片。客户端按 JPEG 压缩，服务端按文件头校验。
  Future<NutritionLabelScanResult> scan(Uint8List bytes) async {
    final response = await _client.dio.post(
      '/nutrition/scan-label',
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: 'label.jpg',
          contentType: DioMediaType('image', 'jpeg'),
        ),
      }),
      options: Options(
        // dio 全局默认 Content-Type 是 application/json，multipart 必须显式覆盖
        headers: {'Content-Type': 'multipart/form-data'},
        // 识别要等模型看完图，全局 30s 接收超时不够
        sendTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 120),
      ),
    );
    return NutritionLabelScanResult.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }
}
