import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../l10n/app_localizations.dart';
import '../utils/price_prefill.dart';

/// 质量类数量按斤附注（「（= 1 斤）」）：用户级开关（单位偏好），整半斤才附注；
/// 纯展示层，不影响存储与计算。与 web 端 useUserUnits.massJinNote 同口径。
class MassJinNote extends ConsumerWidget {
  final Object? quantity;
  final String? unit;
  final TextStyle? style;

  const MassJinNote({
    super.key,
    required this.quantity,
    this.unit,
    this.style,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref
            .read(authProvider)
            .user
            ?.unitPreferences
            ?.massJinAnnotation ??
        false;
    if (!enabled) return const SizedBox.shrink();
    final value = massJinAnnotationValue(quantity, unit);
    if (value == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Text(
      l10n.priceJinAnnotation(value),
      style: style,
    );
  }
}
