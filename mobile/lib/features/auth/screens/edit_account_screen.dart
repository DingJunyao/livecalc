import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/api/auth_interceptor.dart';
import '../../../core/layout/shell_app_bar.dart';
import '../../../shared/widgets/region_select_field.dart';
import '../../merchants/repositories/merchant_repository.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../repositories/auth_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/save_action_button.dart';
import '../../profile/providers/save_button_position_provider.dart';

/// 编辑账号信息：头像（选图 + 方形裁剪 + 上传）+ 用户名/昵称/邮箱/手机 +
/// 所在地区（四级级联）+ 修改密码（可选，与 web 用户信息编辑对齐）。
class EditAccountScreen extends ConsumerStatefulWidget {
  /// 可注入以便测试；生产用默认实现。
  final AuthRepository? repository;

  /// 地区级联的数据仓库，可注入以便测试。
  final MerchantRepository? regionRepository;

  const EditAccountScreen({super.key, this.repository, this.regionRepository});

  @override
  ConsumerState<EditAccountScreen> createState() => _EditAccountScreenState();
}

class _EditAccountScreenState extends ConsumerState<EditAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _username;
  late final TextEditingController _nickname;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _currentPassword;
  late final TextEditingController _newPassword;
  late final TextEditingController _confirmPassword;
  int? _regionId;
  bool _uploading = false;
  bool _saving = false;

  AuthRepository get _repo => widget.repository ?? AuthRepository();

  User get _user => ref.read(authProvider).user!;

  @override
  void initState() {
    super.initState();
    _username = TextEditingController(text: _user.username);
    _nickname = TextEditingController(text: _user.nickname ?? '');
    _email = TextEditingController(text: _user.email);
    _phone = TextEditingController(text: _user.phone ?? '');
    _currentPassword = TextEditingController();
    _newPassword = TextEditingController();
    _confirmPassword = TextEditingController();
    _regionId = _user.regionId;
  }

  @override
  void dispose() {
    _username.dispose();
    _nickname.dispose();
    _email.dispose();
    _phone.dispose();
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final l10n = AppLocalizations.of(context);
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 90,
    );
    if (picked == null || !mounted) return;

    XFile? toUpload = picked;
    // image_cropper 仅 Android/iOS/Web 支持，其他平台直接上传原图。
    if (Platform.isAndroid || Platform.isIOS) {
      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        compressQuality: 90,
        uiSettings: [
          AndroidUiSettings(
              toolbarTitle: l10n.authCropAvatar, lockAspectRatio: true),
          IOSUiSettings(),
        ],
      );
      if (cropped == null) return; // 用户取消裁剪
      toUpload = XFile(cropped.path);
    }

    setState(() => _uploading = true);
    try {
      await _repo.uploadAvatar(toUpload);
      await ref.read(authProvider.notifier).refreshUser();
      if (mounted) _toast(l10n.authAvatarUpdated);
    } catch (_) {
      if (mounted) _toast(l10n.authAvatarUploadFailed);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final user = _user;
    final body = <String, dynamic>{};
    final username = _username.text.trim();
    if (username != user.username) body['username'] = username;
    final nickname = _nickname.text.trim();
    if (nickname != (user.nickname ?? '')) body['nickname'] = nickname;
    final email = _email.text.trim();
    if (email != user.email) body['email'] = email;
    final phone = _phone.text.trim();
    if (phone != (user.phone ?? '')) body['phone'] = phone;
    if (_regionId != user.regionId) body['region_id'] = _regionId;
    // 密码：填了新密码才整组提交（对齐 web：当前密码 + 新密码两次一致）
    final newPwd = _newPassword.text;
    if (newPwd.isNotEmpty) {
      body['current_password'] =
          sha256.convert(utf8.encode(_currentPassword.text)).toString();
      body['new_password'] = sha256.convert(utf8.encode(newPwd)).toString();
    }
    if (body.isEmpty) {
      _toast(l10n.authNoChangesToSave);
      return;
    }

    setState(() => _saving = true);
    try {
      final resp = await _repo.updateAccount(body);
      if (resp.accessToken != null && resp.refreshToken != null) {
        await AuthInterceptor.saveTokens(resp.accessToken!, resp.refreshToken!);
      }
      ref.read(authProvider.notifier).applyUser(resp.user);
      if (mounted) {
        _toast(l10n.authSaved);
        context.pop();
      }
    } on DioException catch (e) {
      if (mounted) _toast(_extractDetail(e, l10n));
    } catch (_) {
      if (mounted) _toast(l10n.authSaveFailedRetry);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// 提取后端 400 detail（可能是字符串或验证错误列表）。
  String _extractDetail(DioException e, AppLocalizations l10n) {
    final data = e.response?.data;
    if (data is Map && data['detail'] is String) {
      return data['detail'] as String;
    }
    return l10n.authSaveFailedCheckInput;
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authProvider).user;
    final initial = user?.displayName.isNotEmpty == true
        ? user!.displayName[0]
        : l10n.commonUserInitial;

    final savePosition = ref.watch(saveButtonPositionProvider);
    return Scaffold(
      appBar: ShellAppBar(
        title: Text(l10n.authEditAccountTitle),
        actions: [
          ...saveAppBarActions(
            context: context,
            position: savePosition,
            onSave: _saving ? null : _save,
            label: _saving ? l10n.authSaving : l10n.commonSave,
          ),
        ],
      ),
      bottomNavigationBar: saveBottomBar(
        context: context,
        position: savePosition,
        onSave: _saving ? null : _save,
        label: _saving ? l10n.authSaving : l10n.commonSave,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 头像区
            Center(
              child: Column(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        foregroundImage: user?.avatarUrl != null
                            ? NetworkImage(user!.avatarUrl!)
                            : null,
                        onForegroundImageError: user?.avatarUrl == null
                            ? null
                            : (error, stack) {
                                // 清掉失败缓存，允许下次重建重试（同 profile_screen）
                                NetworkImage(user!.avatarUrl!).evict();
                                debugPrint(
                                    '[avatar] load failed: ${user.avatarUrl} -> $error');
                              },
                        child: Text(initial,
                            style: theme.textTheme.headlineMedium),
                      ),
                      if (_uploading)
                        const Positioned.fill(
                          child: Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _uploading ? null : _pickAvatar,
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: Text(l10n.authTapChangeAvatar),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _username,
              decoration: InputDecoration(
                labelText: l10n.authUsernameLabel,
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.length < 3 || t.length > 50) {
                  return l10n.authUsernameLength;
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nickname,
              decoration: InputDecoration(
                labelText: l10n.authNickname,
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                if ((v?.trim().length ?? 0) > 50) {
                  return l10n.authNicknameMaxLength;
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: l10n.authEmail,
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.isEmpty ||
                    !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
                  return l10n.authEditEmailInvalid;
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: l10n.authPhoneOptional,
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.isNotEmpty && !RegExp(r'^1[3-9]\d{9}$').hasMatch(t)) {
                  return l10n.authPhoneInvalid;
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            Text(l10n.authRegion,
                style: theme.textTheme.titleSmall
                    ?.copyWith(color: theme.colorScheme.outline)),
            const SizedBox(height: 8),
            RegionSelectField(
              value: _regionId,
              repository: widget.regionRepository,
              onChanged: (v) => setState(() => _regionId = v),
            ),
            const SizedBox(height: 24),
            Text(l10n.authChangePasswordOptional,
                style: theme.textTheme.titleSmall
                    ?.copyWith(color: theme.colorScheme.outline)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _currentPassword,
              obscureText: true,
              decoration: InputDecoration(
                labelText: l10n.authCurrentPassword,
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                if ((_newPassword.text.isNotEmpty ||
                        _confirmPassword.text.isNotEmpty) &&
                    (v?.isEmpty ?? true)) {
                  return l10n.authCurrentPasswordRequired;
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _newPassword,
              obscureText: true,
              decoration: InputDecoration(
                labelText: l10n.authNewPassword,
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                final t = v ?? '';
                if (t.isNotEmpty && t.length < 6) {
                  return l10n.authNewPasswordMinLength;
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmPassword,
              obscureText: true,
              decoration: InputDecoration(
                labelText: l10n.authConfirmNewPassword,
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                if (v != _newPassword.text) {
                  return l10n.authPasswordsDoNotMatch;
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }
}
