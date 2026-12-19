import '../../../shared/utils/image_url.dart';

/// 单位偏好中的一个单位（后端 UnitPreference：id/name/abbreviation）。
class UnitPreference {
  final int id;
  final String name;
  final String abbreviation;

  const UnitPreference({
    required this.id,
    required this.name,
    required this.abbreviation,
  });

  factory UnitPreference.fromJson(Map<String, dynamic> json) {
    return UnitPreference(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      abbreviation: json['abbreviation'] as String? ?? '',
    );
  }
}

/// 用户的单位偏好（后端 unit_preferences，字段均可为 null）。
class UnitPreferences {
  final String? energyUnit; // kcal | kJ
  final UnitPreference? massUnit;
  final UnitPreference? volumeUnit;
  final UnitPreference? priceUnit;

  /// 质量类数量按斤附注显示（「500g（= 1 斤）」）：仅展示层。
  final bool massJinAnnotation;

  const UnitPreferences({
    this.energyUnit,
    this.massUnit,
    this.volumeUnit,
    this.priceUnit,
    this.massJinAnnotation = false,
  });

  factory UnitPreferences.fromJson(Map<String, dynamic> json) {
    UnitPreference? pref(String key) {
      final v = json[key];
      if (v is Map<String, dynamic>) return UnitPreference.fromJson(v);
      return null;
    }

    return UnitPreferences(
      energyUnit: json['energy_unit'] as String?,
      massUnit: pref('mass_unit'),
      volumeUnit: pref('volume_unit'),
      priceUnit: pref('price_unit'),
      massJinAnnotation: json['mass_jin_annotation'] == true,
    );
  }
}

class User {
  final int id;
  final String username;
  final String email;
  final String? phone;
  final bool isAdmin;
  final String? avatar;
  final String? nickname;
  final Map<String, double?> nutritionGoals;
  final double? dailyBudget;
  final UnitPreferences? unitPreferences;
  final String? defaultCurrency;
  final String? defaultCalcScope;

  /// 自定义计算范围 id（user_calc_scopes.id）；设置时优先于 defaultCalcScope。
  final int? defaultCalcScopeId;
  final String? effectiveCurrency;
  final int? regionId;
  final String? locale;
  final String? formatLocale;

  const User({
    required this.id,
    required this.username,
    required this.email,
    this.phone,
    this.isAdmin = false,
    this.avatar,
    this.nickname,
    this.nutritionGoals = const {},
    this.dailyBudget,
    this.unitPreferences,
    this.defaultCurrency,
    this.defaultCalcScope,
    this.defaultCalcScopeId,
    this.effectiveCurrency,
    this.regionId,
    this.locale,
    this.formatLocale,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    final goals = <String, double?>{};
    final rawGoals = json['nutrition_goals'];
    if (rawGoals is Map<String, dynamic>) {
      rawGoals.forEach((key, value) {
        goals[key] = (value as num?)?.toDouble();
      });
    }
    return User(
      id: json['id'] as int,
      username: json['username'] as String,
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String?,
      isAdmin: json['is_admin'] as bool? ?? false,
      avatar: json['avatar'] as String?,
      nickname: json['nickname'] as String?,
      nutritionGoals: goals,
      dailyBudget: (json['daily_budget'] as num?)?.toDouble(),
      unitPreferences: json['unit_preferences'] is Map<String, dynamic>
          ? UnitPreferences.fromJson(
              json['unit_preferences'] as Map<String, dynamic>)
          : null,
      defaultCurrency: json['default_currency'] as String?,
      defaultCalcScope: json['default_calc_scope'] as String?,
      defaultCalcScopeId: (json['default_calc_scope_id'] as num?)?.toInt(),
      effectiveCurrency: json['effective_currency'] as String?,
      regionId: (json['region_id'] as num?)?.toInt(),
      locale: json['locale'] as String?,
      formatLocale: json['format_locale'] as String?,
    );
  }

  /// 实际币种：手选优先，其次按地区推导（后端 effective_currency），最后 CNY。
  String get currency => defaultCurrency ?? effectiveCurrency ?? 'CNY';

  /// 显示名：昵称优先，无昵称回退用户名（对齐 web displayName）。
  String get displayName {
    final n = nickname;
    return (n != null && n.isNotEmpty) ? n : username;
  }

  /// 头像 URL：avatar 可能是 storage key、旧格式 `/static/images/...` 或绝对 URL，
  /// 统一经 [resolveImageUrl] 解析（与 web 端同一套规则）。
  String? get avatarUrl {
    final a = avatar;
    if (a == null || a.isEmpty) return null;
    final url = resolveImageUrl(a);
    return url.isEmpty ? null : url;
  }
}
