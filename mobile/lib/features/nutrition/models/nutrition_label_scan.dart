import '../../../shared/utils/nutrition_basis.dart';

/// 拍照读营养成分表的警告码（与后端 normalize_scan / web 同一套，文案在各端 l10n）。
enum ScanWarningCode { valueUnreadable, unitUnknown, duplicate, bound, unreadable, basisFallback }

/// 一条识别警告：哪一项没录进来 / 需要核对。
class ScanWarning {
  final ScanWarningCode code;
  final String? name;
  final String? unit;
  final String? bound;
  final double? value;

  const ScanWarning({
    required this.code,
    this.name,
    this.unit,
    this.bound,
    this.value,
  });

  factory ScanWarning.fromJson(Map<String, dynamic> json) {
    return ScanWarning(
      code: _codeOf(json['code']),
      name: json['name'] as String?,
      unit: json['unit'] as String?,
      bound: json['bound'] as String?,
      value: _toDouble(json['value']),
    );
  }

  static ScanWarningCode _codeOf(Object? raw) {
    return switch (raw) {
      'value_unreadable' => ScanWarningCode.valueUnreadable,
      'unit_unknown' => ScanWarningCode.unitUnknown,
      'duplicate' => ScanWarningCode.duplicate,
      'bound' => ScanWarningCode.bound,
      'unreadable' => ScanWarningCode.unreadable,
      _ => ScanWarningCode.basisFallback,
    };
  }
}

/// 识别出的一个营养素：[name] 是规范中文名（已知的稳定 key）或标签原文，
/// 移动端营养编辑器直接把它当行标签；[key] 是与定义表一致的稳定 key（自定义项为 null）。
class ScannedNutrient {
  final String? key;
  final String name;
  final double value;
  final String unit;
  final String rawName;

  const ScannedNutrient({
    required this.key,
    required this.name,
    required this.value,
    required this.unit,
    required this.rawName,
  });

  factory ScannedNutrient.fromJson(Map<String, dynamic> json) {
    return ScannedNutrient(
      key: json['key'] as String?,
      name: (json['name'] as String?) ?? '',
      value: _toDouble(json['value']) ?? 0,
      unit: (json['unit'] as String?) ?? 'g',
      rawName: (json['raw_name'] as String?) ?? (json['name'] as String?) ?? '',
    );
  }
}

/// 一次拍照识别的结果（只预填不落库，保存仍走营养编辑器原有链路）。
class NutritionLabelScanResult {
  final List<ScannedNutrient> nutrients;
  final NutritionBasis basis;
  final String? productName;
  final List<ScanWarning> warnings;
  final String method;
  final String provider;

  const NutritionLabelScanResult({
    required this.nutrients,
    required this.basis,
    this.productName,
    this.warnings = const [],
    this.method = '',
    this.provider = '',
  });

  factory NutritionLabelScanResult.fromJson(Map<String, dynamic> json) {
    return NutritionLabelScanResult(
      nutrients: [
        for (final item in (json['nutrients'] as List? ?? const []))
          if (item is Map)
            ScannedNutrient.fromJson(Map<String, dynamic>.from(item)),
      ],
      basis: NutritionBasis(
        amount: normalizeBasisAmount(
            (json['basis'] as Map?)?['amount'] ?? kDefaultNutritionBasisAmount),
        unit: normalizeBasisUnit((json['basis'] as Map?)?['unit']),
      ),
      productName: _text(json['product_name']),
      warnings: [
        for (final item in (json['warnings'] as List? ?? const []))
          if (item is Map) ScanWarning.fromJson(Map<String, dynamic>.from(item)),
      ],
      method: (json['method'] as String?) ?? '',
      provider: (json['provider'] as String?) ?? '',
    );
  }
}

/// 当前用户能否使用拍照识别；不可用时 [reason] 说明原因
/// （scope_disabled / method_rule / not_configured / byok_unavailable / limit_reached）。
class NutritionLabelScanStatus {
  final bool available;
  final String? reason;
  final String method;
  final String? provider;

  /// 今日剩余次数（系统 AI 且设了上限时才有；BYOK / 本地不设限为 null）
  final int? remaining;

  const NutritionLabelScanStatus({
    required this.available,
    this.reason,
    required this.method,
    this.provider,
    this.remaining,
  });

  /// 额度用完：保留入口但禁用并提示（其余不可用原因直接不显示入口）。
  bool get limitReached => !available && reason == 'limit_reached';

  factory NutritionLabelScanStatus.fromJson(Map<String, dynamic> json) {
    return NutritionLabelScanStatus(
      available: json['available'] == true,
      reason: json['reason'] as String?,
      method: (json['method'] as String?) ?? 'rule',
      provider: json['provider'] as String?,
      remaining: _toInt(json['remaining']),
    );
  }
}

double? _toDouble(Object? value) => switch (value) {
      num v => v.toDouble(),
      String v => double.tryParse(v.trim()),
      _ => null,
    };

int? _toInt(Object? value) => switch (value) {
      int v => v,
      num v => v.toInt(),
      String v => int.tryParse(v.trim()),
      _ => null,
    };

String? _text(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}
