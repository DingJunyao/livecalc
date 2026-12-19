import 'dart:typed_data';

import 'package:com_a4ding_livecalc/features/nutrition/models/nutrition_label_scan.dart';
import 'package:com_a4ding_livecalc/features/nutrition/repositories/nutrition_label_scan_repository.dart';

/// 测试用拍照识别仓库：默认「不可用」（编辑器不渲染入口，也不打网络）。
/// 与 `basisUnitsLoader` / `usdaRepository` 一样是取数缝：构造 `NutritionEditScreen`
/// 的既有测试注入它，避免 initState 里真实的 HTTP 请求留下未完成的超时计时器。
class FakeNutritionLabelScanRepository implements NutritionLabelScanRepository {
  final NutritionLabelScanStatus statusValue;
  final NutritionLabelScanResult? scanResult;

  const FakeNutritionLabelScanRepository({
    this.statusValue = const NutritionLabelScanStatus(
      available: false,
      reason: 'not_configured',
      method: 'rule',
    ),
    this.scanResult,
  });

  @override
  Future<NutritionLabelScanStatus> status() async => statusValue;

  @override
  Future<NutritionLabelScanResult> scan(Uint8List bytes) async {
    final result = scanResult;
    if (result == null) throw StateError('FakeNutritionLabelScanRepository: no scanResult');
    return result;
  }
}
