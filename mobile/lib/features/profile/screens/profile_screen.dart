import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../../core/layout/shell_app_bar.dart';
import '../../../core/layout/vertical_bar_edge.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/repositories/auth_repository.dart';
import '../../calc_scope/models/calc_scope.dart';
import '../../calc_scope/repositories/calc_scope_repository.dart';
import '../../../core/api/api_client.dart';
import '../../../core/i18n/locale_settings.dart';
import '../providers/startup_page_provider.dart';
import '../providers/save_button_position_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/directional_icons.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Scaffold(
      appBar: ShellAppBar(title: Text(l10n.profileTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User info card：点击进入编辑页，显示昵称与头像
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.push('/profile/account'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  CircleAvatar(
                    radius: 32,
                    foregroundImage: user?.avatarUrl != null
                        ? NetworkImage(user!.avatarUrl!)
                        : null,
                    // 加载失败保留首字母兜底，但把 URL 与错误打进日志：
                    // 之前静默吞掉，排查「头像不显示」时无从下手。
                    onForegroundImageError: user?.avatarUrl == null
                        ? null
                        : (error, stack) {
                            // 失败项常驻 imageCache：不清理的话，即使之后网络/服务
                            // 恢复，同一 URL 也不会再重试（真机排查时踩过）。
                            NetworkImage(user!.avatarUrl!).evict();
                            debugPrint(
                                '[avatar] load failed: ${user.avatarUrl} -> $error');
                          },
                    child: Text(
                        user?.displayName.isNotEmpty == true
                            ? user!.displayName[0]
                            : l10n.commonUserInitial,
                        style: theme.textTheme.titleLarge),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(user?.displayName ?? l10n.profileAnonymousUser,
                            style: theme.textTheme.titleLarge),
                        Text(user?.email ?? '',
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: theme.colorScheme.outline)),
                      ])),
                  Icon(DirectionalIcons.forwardChevron(context),
                      color: Colors.grey),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Settings section
          Text(l10n.profileSettings,
              style: theme.textTheme.titleSmall
                  ?.copyWith(color: theme.colorScheme.outline)),
          const SizedBox(height: 8),
          Card(
              child: Column(children: [
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: Text(l10n.profileStartupPage),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(_startupPageDisplayName(
                    ref.watch(startupPageProvider), l10n)),
                Icon(DirectionalIcons.forwardChevron(context),
                    color: Colors.grey),
              ]),
              onTap: () => _showStartupPageDialog(context, ref),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.currency_exchange),
              title: Text(l10n.profileDefaultCurrency),
              subtitle: Text(user?.defaultCurrency ?? l10n.profileFollowRegion),
              trailing: Icon(DirectionalIcons.forwardChevron(context),
                  color: Colors.grey),
              onTap: () => _showDefaultCurrencyDialog(context, ref),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.public),
              title: Text(l10n.profileDefaultCalcScope),
              subtitle: Text(user?.defaultCalcScopeId != null
                  ? l10n.profileCustomCalcScopes
                  : _calcScopeDisplayName(user?.defaultCalcScope, l10n)),
              trailing: Icon(DirectionalIcons.forwardChevron(context),
                  color: Colors.grey),
              onTap: () => _showDefaultCalcScopeDialog(context, ref),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.layers_outlined),
              title: Text(l10n.profileCustomCalcScopes),
              subtitle: Text(l10n.profileCustomCalcScopesSubtitle),
              trailing: Icon(DirectionalIcons.forwardChevron(context),
                  color: Colors.grey),
              onTap: () => context.push('/profile/calc-scopes'),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(l10n.profileLanguage),
              trailing: Icon(DirectionalIcons.forwardChevron(context),
                  color: Colors.grey),
              onTap: () => _showLanguageDialog(context, ref),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.numbers),
              title: Text(l10n.profileRegionalFormat),
              trailing: Icon(DirectionalIcons.forwardChevron(context),
                  color: Colors.grey),
              onTap: () => _showRegionalFormatDialog(context, ref),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.save_outlined),
              title: Text(l10n.profileSaveButtonPosition),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(_saveButtonPositionDisplayName(
                    ref.watch(saveButtonPositionProvider), l10n)),
                Icon(DirectionalIcons.forwardChevron(context),
                    color: Colors.grey),
              ]),
              onTap: () => _showSaveButtonPositionDialog(context, ref),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.scale),
              title: Text(l10n.profileUnitPreferences),
              onTap: () => context.push('/profile/settings/unit-preferences'),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.restaurant),
              title: Text(l10n.profileNutritionGoals),
              onTap: () => context.push('/profile/settings/nutrition-goals'),
            ),
          ])),
          const SizedBox(height: 24),

          // My data section
          Text(l10n.profileMyData,
              style: theme.textTheme.titleSmall
                  ?.copyWith(color: theme.colorScheme.outline)),
          const SizedBox(height: 8),
          Card(
              child: Column(children: [
            ListTile(
                leading: const Icon(Icons.rate_review_outlined),
                title: Text(l10n.profileMyProposals),
                onTap: () => context.push('/profile/proposals')),
            const Divider(height: 1),
            ListTile(
                leading: const Icon(Icons.place_outlined),
                title: Text(l10n.profileMyPlaces),
                onTap: () => context.push('/profile/places')),
            const Divider(height: 1),
            ListTile(
                leading: const Icon(Icons.block_outlined),
                title: Text(l10n.blacklistTitle),
                onTap: () => context.push('/profile/blacklist')),
          ])),
          const SizedBox(height: 16),
          // 法律文档（商店要求：应用内可访问隐私政策）
          Card(
              child: Column(children: [
            ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: Text(l10n.legalPrivacyPolicy),
                onTap: () => context.push('/legal/privacy')),
            const Divider(height: 1),
            ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text(l10n.legalTermsOfService),
                onTap: () => context.push('/legal/terms')),
            const Divider(height: 1),
            // 关于：版本、AI 模型备案信息、地图审图号、联系方式
            ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(l10n.aboutTitle),
                onTap: () => context.push('/about')),
          ])),
          const SizedBox(height: 32),

          // Logout
          SafeArea(
            child: OutlinedButton.icon(
              onPressed: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
              icon: const Icon(Icons.logout),
              label: Text(l10n.profileLogout),
              style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error),
            ),
          ),
          const SizedBox(height: 8),
          // 注销账号（App Store 5.1.1(v) / Google Play 账号删除政策）
          TextButton.icon(
            onPressed: () => _showDeleteAccountDialog(context, ref),
            icon: const Icon(Icons.person_remove_outlined, size: 18),
            label: Text(l10n.deleteAccountTitle),
            style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error),
          ),
        ],
      ),
    );
  }
}

/// 注销账号确认对话框：要求输入密码，成功后清本地状态并回到登录页。
Future<void> _showDeleteAccountDialog(
    BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final passwordController = TextEditingController();
  String? error;
  var busy = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final theme = Theme.of(ctx);
        return AlertDialog(
          title: Text(l10n.deleteAccountTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.deleteAccountWarning,
                    style: theme.textTheme.bodyMedium),
                const SizedBox(height: 16),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  enabled: !busy,
                  decoration: InputDecoration(
                      labelText: l10n.deleteAccountPasswordLabel),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!,
                      style: TextStyle(color: theme.colorScheme.error)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.of(ctx).pop(),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error),
              onPressed: busy
                  ? null
                  : () async {
                      if (passwordController.text.isEmpty) {
                        setState(
                            () => error = l10n.deleteAccountPasswordRequired);
                        return;
                      }
                      setState(() {
                        busy = true;
                        error = null;
                      });
                      final message = await ref
                          .read(authProvider.notifier)
                          .deleteAccount(passwordController.text);
                      if (!ctx.mounted) return;
                      if (message != null) {
                        setState(() {
                          busy = false;
                          error = message.localized(l10n);
                        });
                        return;
                      }
                      Navigator.of(ctx).pop();
                      if (context.mounted) context.go('/login');
                    },
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(l10n.deleteAccountConfirm),
            ),
          ],
        );
      },
    ),
  );
  passwordController.dispose();
}

/// 启动时起始页单选对话框：点选即生效并关闭。
Future<void> _showStartupPageDialog(BuildContext context, WidgetRef ref) async {
  final current = ref.read(startupPageProvider);
  final l10n = AppLocalizations.of(context);
  final selected = await showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(l10n.profileStartupPage),
      children: [
        RadioGroup<String>(
          groupValue: current,
          onChanged: (v) => Navigator.of(ctx).pop(v),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final page in kStartupPages)
                RadioListTile<String>(
                  value: page,
                  title: Text(_startupPageDisplayName(page, l10n)),
                ),
            ],
          ),
        ),
      ],
    ),
  );
  if (selected != null && selected != current) {
    await ref.read(startupPageProvider.notifier).setPage(selected);
  }
}

String _startupPageDisplayName(String page, AppLocalizations l10n) {
  switch (page) {
    case 'prices':
      return l10n.profileStartupPagePrices;
    case 'recipes':
      return l10n.profileStartupPageRecipes;
    default:
      return l10n.profileStartupPageHome;
  }
}

/// 保存按钮位置单选对话框：点选即生效（仅存本机）并关闭。
Future<void> _showSaveButtonPositionDialog(
    BuildContext context, WidgetRef ref) async {
  final current = ref.read(saveButtonPositionProvider);
  final l10n = AppLocalizations.of(context);
  // 弹层挂在根导航上，拿不到壳层的 DuoLayoutScope → 先在这里判断是不是 Duo。
  // 与壳层 _isDuo 同口径：普通 iPhone 真机上报的遮挡区/侧别不可靠，必须先过
  // 屏幕比例闸门，否则非 Duo 设备也会看到「保存按钮固定在侧边栏」的提示。
  final duoInfo = DuoLayoutScope.infoOf(context);
  final isDuo = duoInfo != null &&
      isFoldableScreenShape(MediaQuery.sizeOf(context)) &&
      (duoInfo.hasDuoCluster || duoInfo.edge != VerticalBarEdge.unspecified);
  final selected = await showDialog<SaveButtonPosition>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(l10n.profileSaveButtonPosition),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(
            l10n.saveButtonPositionHint,
            style: Theme.of(ctx).textTheme.bodySmall,
          ),
        ),
        if (isDuo)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 16,
                  color: Theme.of(ctx).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.saveButtonPositionDuoRailNote,
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ),
              ],
            ),
          ),
        RadioGroup<SaveButtonPosition>(
          groupValue: current,
          onChanged: (v) => Navigator.of(ctx).pop(v),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final position in SaveButtonPosition.values)
                RadioListTile<SaveButtonPosition>(
                  value: position,
                  title: Text(_saveButtonPositionDisplayName(position, l10n)),
                ),
            ],
          ),
        ),
      ],
    ),
  );
  if (selected != null && selected != current) {
    await ref.read(saveButtonPositionProvider.notifier).setPosition(selected);
  }
}

String _saveButtonPositionDisplayName(
    SaveButtonPosition position, AppLocalizations l10n) {
  return position == SaveButtonPosition.bottom
      ? l10n.saveButtonPositionBottom
      : l10n.saveButtonPositionTop;
}

String _calcScopeDisplayName(String? scope, AppLocalizations l10n) {
  switch (scope) {
    case '':
      return l10n.profileCalcScopeAll;
    case 'province':
      return l10n.profileCalcScopeProvince;
    case 'city':
      return l10n.profileCalcScopeCity;
    case 'county':
      return l10n.profileCalcScopeCounty;
    default:
      return l10n.profileCalcScopeCountry;
  }
}

const List<Map<String, String>> _fallbackCurrencies = [
  {'code': 'CNY', 'symbol': '¥'},
  {'code': 'USD', 'symbol': r'$'},
  {'code': 'EUR', 'symbol': '€'},
  {'code': 'GBP', 'symbol': '£'},
  {'code': 'JPY', 'symbol': '¥'},
  {'code': 'HKD', 'symbol': 'HK\$'},
  {'code': 'KRW', 'symbol': '₩'},
  {'code': 'SGD', 'symbol': 'S\$'},
  {'code': 'AUD', 'symbol': 'A\$'},
  {'code': 'CAD', 'symbol': 'C\$'},
  {'code': 'TWD', 'symbol': 'NT\$'},
  {'code': 'THB', 'symbol': '฿'},
  {'code': 'MYR', 'symbol': 'RM'},
  {'code': 'VND', 'symbol': '₫'},
  {'code': 'RUB', 'symbol': '₽'},
  {'code': 'AED', 'symbol': 'د.إ'},
  {'code': 'BGN', 'symbol': 'лв'},
  {'code': 'BRL', 'symbol': 'R\$'},
  {'code': 'CHF', 'symbol': 'CHF'},
  {'code': 'CZK', 'symbol': 'Kč'},
  {'code': 'DKK', 'symbol': 'kr'},
  {'code': 'HUF', 'symbol': 'Ft'},
  {'code': 'IDR', 'symbol': 'Rp'},
  {'code': 'ILS', 'symbol': '₪'},
  {'code': 'INR', 'symbol': '₹'},
  {'code': 'ISK', 'symbol': 'kr'},
  {'code': 'MXN', 'symbol': 'Mex\$'},
  {'code': 'NOK', 'symbol': 'kr'},
  {'code': 'NZD', 'symbol': 'NZ\$'},
  {'code': 'PHP', 'symbol': '₱'},
  {'code': 'PLN', 'symbol': 'zł'},
  {'code': 'RON', 'symbol': 'lei'},
  {'code': 'SEK', 'symbol': 'kr'},
  {'code': 'TRY', 'symbol': '₺'},
  {'code': 'ZAR', 'symbol': 'R'},
];

/// 内置币种文案表；未知币种返回 null，交由调用方回退到接口名称或币种代码。
String? _localizedCurrencyName(String code, AppLocalizations l10n) {
  switch (code) {
    case 'CNY':
      return l10n.profileCurrencyNameCNY;
    case 'USD':
      return l10n.profileCurrencyNameUSD;
    case 'EUR':
      return l10n.profileCurrencyNameEUR;
    case 'GBP':
      return l10n.profileCurrencyNameGBP;
    case 'JPY':
      return l10n.profileCurrencyNameJPY;
    case 'HKD':
      return l10n.profileCurrencyNameHKD;
    case 'KRW':
      return l10n.profileCurrencyNameKRW;
    case 'SGD':
      return l10n.profileCurrencyNameSGD;
    case 'AUD':
      return l10n.profileCurrencyNameAUD;
    case 'CAD':
      return l10n.profileCurrencyNameCAD;
    case 'TWD':
      return l10n.profileCurrencyNameTWD;
    case 'THB':
      return l10n.profileCurrencyNameTHB;
    case 'MYR':
      return l10n.profileCurrencyNameMYR;
    case 'VND':
      return l10n.profileCurrencyNameVND;
    case 'RUB':
      return l10n.profileCurrencyNameRUB;
    case 'AED':
      return l10n.profileCurrencyNameAED;
    case 'BGN':
      return l10n.profileCurrencyNameBGN;
    case 'BRL':
      return l10n.profileCurrencyNameBRL;
    case 'CHF':
      return l10n.profileCurrencyNameCHF;
    case 'CZK':
      return l10n.profileCurrencyNameCZK;
    case 'DKK':
      return l10n.profileCurrencyNameDKK;
    case 'HUF':
      return l10n.profileCurrencyNameHUF;
    case 'IDR':
      return l10n.profileCurrencyNameIDR;
    case 'ILS':
      return l10n.profileCurrencyNameILS;
    case 'INR':
      return l10n.profileCurrencyNameINR;
    case 'ISK':
      return l10n.profileCurrencyNameISK;
    case 'MXN':
      return l10n.profileCurrencyNameMXN;
    case 'NOK':
      return l10n.profileCurrencyNameNOK;
    case 'NZD':
      return l10n.profileCurrencyNameNZD;
    case 'PHP':
      return l10n.profileCurrencyNamePHP;
    case 'PLN':
      return l10n.profileCurrencyNamePLN;
    case 'RON':
      return l10n.profileCurrencyNameRON;
    case 'SEK':
      return l10n.profileCurrencyNameSEK;
    case 'TRY':
      return l10n.profileCurrencyNameTRY;
    case 'ZAR':
      return l10n.profileCurrencyNameZAR;
    default:
      return null;
  }
}

/// 币种显示名：优先接口已按 Accept-Language 本地化的 display_name，
/// 其次本地文案表（接口不可用时的兜底），最后回退原始 name / 币种代码。
String _currencyDisplayName(
    Map<String, dynamic> currency, AppLocalizations l10n) {
  final code = currency['code']?.toString() ?? '';
  final displayName = currency['display_name']?.toString().trim();
  if (displayName != null && displayName.isNotEmpty) return displayName;

  final localized = _localizedCurrencyName(code, l10n);
  if (localized != null) return localized;

  final name = currency['name']?.toString().trim();
  if (name != null && name.isNotEmpty) return name;

  return code;
}

Future<List<Map<String, dynamic>>> _fetchCurrencies() async {
  try {
    final response = await ApiClient.instance.dio.get('/currencies');
    final data = response.data;
    final list = (data is List)
        ? data
        : ((data is Map ? data['items'] as List? : null) ?? const []);
    return [
      for (final item in list)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  } catch (_) {
    return const [];
  }
}

Future<void> _showDefaultCurrencyDialog(
    BuildContext context, WidgetRef ref) async {
  final current = ref.read(authProvider).user?.defaultCurrency;
  final fetched = await _fetchCurrencies();
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context);
  final currencies = fetched.isNotEmpty
      ? fetched
      : <Map<String, dynamic>>[
          for (final c in _fallbackCurrencies) Map<String, dynamic>.from(c),
        ];
  final selected = await showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(l10n.profileDefaultCurrency),
      children: [
        RadioGroup<String>(
          groupValue: current,
          onChanged: (v) => Navigator.of(ctx).pop(v),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final c in currencies)
                RadioListTile<String>(
                  value: c['code'] as String? ?? '',
                  title: Text(
                    '${_currencyDisplayName(c, l10n)} ${c['code']}',
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
  if (selected == null || selected == current) return;
  if (!context.mounted) return;
  await _saveLocaleSettings(
    context,
    ref,
    defaultCurrency: selected,
  );
}

Future<void> _showDefaultCalcScopeDialog(
    BuildContext context, WidgetRef ref) async {
  final user = ref.read(authProvider).user;
  final l10n = AppLocalizations.of(context);
  // 自定义范围也参与选择（value 形如 custom:<id>，与 web 一致）
  final scopes = await _fetchCalcScopes();
  final current = user?.defaultCalcScopeId != null
      ? 'custom:${user!.defaultCalcScopeId}'
      : (user?.defaultCalcScope ?? 'country');
  if (!context.mounted) return;
  final selected = await showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(l10n.profileDefaultCalcScope),
      children: [
        RadioGroup<String>(
          groupValue: current,
          onChanged: (v) => Navigator.of(ctx).pop(v),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<String>(
                  value: '', title: Text(l10n.profileCalcScopeAll)),
              RadioListTile<String>(
                  value: 'country', title: Text(l10n.profileCalcScopeCountry)),
              RadioListTile<String>(
                  value: 'province',
                  title: Text(l10n.profileCalcScopeProvince)),
              RadioListTile<String>(
                  value: 'city', title: Text(l10n.profileCalcScopeCity)),
              RadioListTile<String>(
                  value: 'county', title: Text(l10n.profileCalcScopeCounty)),
              for (final scope in scopes)
                RadioListTile<String>(
                  value: 'custom:${scope.id}',
                  title: Text(scope.name),
                  subtitle: scope.regionsSummary.isEmpty
                      ? null
                      : Text(scope.regionsSummary,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
            ],
          ),
        ),
      ],
    ),
  );
  if (selected == null || selected == current) return;
  if (!context.mounted) return;
  if (selected.startsWith('custom:')) {
    await _saveLocaleSettings(
      context,
      ref,
      defaultCalcScopeId: int.parse(selected.substring('custom:'.length)),
    );
  } else {
    await _saveLocaleSettings(context, ref, defaultCalcScope: selected);
  }
}

/// 拉取当前用户的自定义计算范围（接口不可用时静默降级为仅内置档位）。
Future<List<CalcScope>> _fetchCalcScopes() async {
  try {
    return await CalcScopeRepository().listScopes();
  } catch (_) {
    return const [];
  }
}

Future<void> _showLanguageDialog(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final options = {
    'zh-CN': l10n.localeOptionZhCN,
    'en-US': l10n.localeOptionEnUS,
    'ar': l10n.localeOptionAr,
  };
  final current = ref.read(localeSettingsProvider).uiLocale;
  final selected = await showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(l10n.profileLanguage),
      children: [
        RadioGroup<String>(
          groupValue: current,
          onChanged: (v) => Navigator.of(ctx).pop(v),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in options.entries)
                RadioListTile<String>(
                  value: entry.key,
                  title: Text(entry.value),
                ),
            ],
          ),
        ),
      ],
    ),
  );
  if (selected == null || selected == current) return;
  if (!context.mounted) return;
  await _saveLocalePreferences(
    context,
    ref,
    uiLocale: selected,
    formatLocale: ref.read(localeSettingsProvider).formatLocale,
    localizedFallback: l10n,
  );
}

Future<void> _showRegionalFormatDialog(
    BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final options = {
    '': l10n.formatOptionFollowLanguage,
    'zh-CN': l10n.formatOptionZhCN,
    'zh-TW': l10n.formatOptionZhTW,
    'en-US': l10n.formatOptionEnUS,
    'en-GB': l10n.formatOptionEnGB,
    'ja-JP': l10n.formatOptionJaJP,
    'de-DE': l10n.formatOptionDeDE,
    'id-ID': l10n.formatOptionIdID,
    'ar-EG': l10n.formatOptionArEG,
  };
  final current = ref.read(localeSettingsProvider).formatLocale ?? '';
  final selected = await showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(l10n.profileRegionalFormat),
      children: [
        RadioGroup<String>(
          groupValue: current,
          onChanged: (v) => Navigator.of(ctx).pop(v),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in options.entries)
                RadioListTile<String>(
                  value: entry.key,
                  title: Text(entry.value),
                ),
            ],
          ),
        ),
      ],
    ),
  );
  if (selected == null || selected == current) return;
  if (!context.mounted) return;
  await _saveLocalePreferences(
    context,
    ref,
    uiLocale: ref.read(localeSettingsProvider).uiLocale,
    formatLocale: selected.isEmpty ? null : selected,
    localizedFallback: l10n,
  );
}

Future<void> _saveLocaleSettings(
  BuildContext context,
  WidgetRef ref, {
  String? defaultCurrency,
  String? defaultCalcScope,
  int? defaultCalcScopeId,
}) async {
  final l10n = AppLocalizations.of(context);
  try {
    final user = await AuthRepository().updateSettings(
      defaultCurrency: defaultCurrency,
      defaultCalcScope: defaultCalcScope,
      defaultCalcScopeId: defaultCalcScopeId,
    );
    ref.read(authProvider.notifier).applyUser(user);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.authSaved)),
      );
    }
  } on DioException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_extractDetail(e, l10n))),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.authSaveFailedRetry)),
      );
    }
  }
}

Future<void> _saveLocalePreferences(
  BuildContext context,
  WidgetRef ref, {
  required String uiLocale,
  required String? formatLocale,
  required AppLocalizations localizedFallback,
}) async {
  try {
    final user = await AuthRepository().updateLocalePreferences(
      locale: uiLocale,
      formatLocale: formatLocale,
    );
    ref.read(authProvider.notifier).applyUser(user);
    await ref.read(localeSettingsProvider.notifier).applyUser(user);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localizedFallback.authSaved)),
      );
    }
  } on DioException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_extractDetail(e, localizedFallback))),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localizedFallback.authSaveFailedRetry)),
      );
    }
  }
}

String _extractDetail(DioException e, AppLocalizations l10n) {
  final data = e.response?.data;
  if (data is Map && data['detail'] is String) {
    return data['detail'] as String;
  }
  return l10n.authSaveFailedCheckInput;
}
