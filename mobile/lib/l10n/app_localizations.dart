import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('zh')
  ];

  /// No description provided for @appTitle.
  ///
  /// In zh, this message translates to:
  /// **'生计 - 生活成本计算器'**
  String get appTitle;

  /// No description provided for @commonSave.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get commonSave;

  /// No description provided for @commonCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get commonCancel;

  /// No description provided for @formExitUnsavedTitle.
  ///
  /// In zh, this message translates to:
  /// **'放弃未保存的修改？'**
  String get formExitUnsavedTitle;

  /// No description provided for @formExitUnsavedBody.
  ///
  /// In zh, this message translates to:
  /// **'你已填写的内容尚未保存，退出后将丢失。'**
  String get formExitUnsavedBody;

  /// No description provided for @formExitDiscard.
  ///
  /// In zh, this message translates to:
  /// **'放弃并退出'**
  String get formExitDiscard;

  /// No description provided for @commonUserInitial.
  ///
  /// In zh, this message translates to:
  /// **'?'**
  String get commonUserInitial;

  /// No description provided for @appBrandShort.
  ///
  /// In zh, this message translates to:
  /// **'生计'**
  String get appBrandShort;

  /// No description provided for @appSigningIn.
  ///
  /// In zh, this message translates to:
  /// **'登录中…'**
  String get appSigningIn;

  /// No description provided for @authServerUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'无法连接到服务器。请确认服务器已启动、地址正确，且当前网络可用，然后重试。'**
  String get authServerUnavailable;

  /// No description provided for @authLoginTitle.
  ///
  /// In zh, this message translates to:
  /// **'登录'**
  String get authLoginTitle;

  /// No description provided for @authLoginSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'请输入账号密码'**
  String get authLoginSubtitle;

  /// No description provided for @authUsername.
  ///
  /// In zh, this message translates to:
  /// **'用户名'**
  String get authUsername;

  /// No description provided for @authPassword.
  ///
  /// In zh, this message translates to:
  /// **'密码'**
  String get authPassword;

  /// No description provided for @authUsernameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入用户名'**
  String get authUsernameRequired;

  /// No description provided for @authPasswordRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入密码'**
  String get authPasswordRequired;

  /// No description provided for @authLoginButton.
  ///
  /// In zh, this message translates to:
  /// **'登录'**
  String get authLoginButton;

  /// No description provided for @authNoAccountRegister.
  ///
  /// In zh, this message translates to:
  /// **'没有账号？去注册'**
  String get authNoAccountRegister;

  /// No description provided for @authServerNotConfigured.
  ///
  /// In zh, this message translates to:
  /// **'未配置服务器'**
  String get authServerNotConfigured;

  /// No description provided for @authChangeServer.
  ///
  /// In zh, this message translates to:
  /// **'更换服务器'**
  String get authChangeServer;

  /// No description provided for @authRegisterTitle.
  ///
  /// In zh, this message translates to:
  /// **'注册'**
  String get authRegisterTitle;

  /// No description provided for @authUsernameMinLength.
  ///
  /// In zh, this message translates to:
  /// **'用户名至少 3 个字符'**
  String get authUsernameMinLength;

  /// No description provided for @authEmail.
  ///
  /// In zh, this message translates to:
  /// **'邮箱'**
  String get authEmail;

  /// No description provided for @authEmailRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入邮箱'**
  String get authEmailRequired;

  /// No description provided for @authEmailInvalid.
  ///
  /// In zh, this message translates to:
  /// **'邮箱格式不正确'**
  String get authEmailInvalid;

  /// No description provided for @authPhoneOptional.
  ///
  /// In zh, this message translates to:
  /// **'手机号（可选）'**
  String get authPhoneOptional;

  /// No description provided for @authInviteCode.
  ///
  /// In zh, this message translates to:
  /// **'邀请码'**
  String get authInviteCode;

  /// No description provided for @authInviteCodeRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入邀请码'**
  String get authInviteCodeRequired;

  /// No description provided for @authConfigLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'注册配置加载失败，请检查网络后重试'**
  String get authConfigLoadFailed;

  /// No description provided for @authRegisterButton.
  ///
  /// In zh, this message translates to:
  /// **'注册'**
  String get authRegisterButton;

  /// No description provided for @authHaveAccountLogin.
  ///
  /// In zh, this message translates to:
  /// **'已有账号？去登录'**
  String get authHaveAccountLogin;

  /// No description provided for @authInviteCodeNowRequired.
  ///
  /// In zh, this message translates to:
  /// **'注册失败：服务器已开启邀请码注册，请填写邀请码'**
  String get authInviteCodeNowRequired;

  /// No description provided for @authServerConfigSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'生活成本计算器'**
  String get authServerConfigSubtitle;

  /// No description provided for @authServerAddress.
  ///
  /// In zh, this message translates to:
  /// **'服务器地址'**
  String get authServerAddress;

  /// No description provided for @authServerAddressHint.
  ///
  /// In zh, this message translates to:
  /// **'https://example.com'**
  String get authServerAddressHint;

  /// No description provided for @authServerAddressRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入服务器地址'**
  String get authServerAddressRequired;

  /// No description provided for @authServerAddressHttpRequired.
  ///
  /// In zh, this message translates to:
  /// **'必须以 http:// 或 https:// 开头'**
  String get authServerAddressHttpRequired;

  /// No description provided for @authConnectionFailed.
  ///
  /// In zh, this message translates to:
  /// **'连接失败：'**
  String get authConnectionFailed;

  /// No description provided for @authConnect.
  ///
  /// In zh, this message translates to:
  /// **'连接'**
  String get authConnect;

  /// No description provided for @authCannotConnectServer.
  ///
  /// In zh, this message translates to:
  /// **'无法连接服务器，请检查地址或网络后重试'**
  String get authCannotConnectServer;

  /// No description provided for @authLoginInvalidCredentials.
  ///
  /// In zh, this message translates to:
  /// **'用户名或密码错误'**
  String get authLoginInvalidCredentials;

  /// No description provided for @authLoginEndpointMissing.
  ///
  /// In zh, this message translates to:
  /// **'登录接口不存在，请确认服务器版本'**
  String get authLoginEndpointMissing;

  /// No description provided for @authServerError.
  ///
  /// In zh, this message translates to:
  /// **'服务器内部错误，请稍后重试'**
  String get authServerError;

  /// No description provided for @authLoginNetworkError.
  ///
  /// In zh, this message translates to:
  /// **'登录失败，请检查网络后重试'**
  String get authLoginNetworkError;

  /// No description provided for @authLoginGenericError.
  ///
  /// In zh, this message translates to:
  /// **'登录失败，请稍后重试'**
  String get authLoginGenericError;

  /// No description provided for @authRegisterFailedDetail.
  ///
  /// In zh, this message translates to:
  /// **'注册失败：{detail}'**
  String authRegisterFailedDetail(Object detail);

  /// No description provided for @authRegisterInvalid.
  ///
  /// In zh, this message translates to:
  /// **'注册失败，请检查注册信息'**
  String get authRegisterInvalid;

  /// No description provided for @authRegisterEndpointMissing.
  ///
  /// In zh, this message translates to:
  /// **'注册接口不存在，请确认服务器版本'**
  String get authRegisterEndpointMissing;

  /// No description provided for @authRegisterServerError.
  ///
  /// In zh, this message translates to:
  /// **'注册失败，请稍后重试'**
  String get authRegisterServerError;

  /// No description provided for @authRegisterNetworkError.
  ///
  /// In zh, this message translates to:
  /// **'注册失败，请检查网络后重试'**
  String get authRegisterNetworkError;

  /// No description provided for @authRegisterGenericError.
  ///
  /// In zh, this message translates to:
  /// **'注册失败，请稍后重试'**
  String get authRegisterGenericError;

  /// No description provided for @authCropAvatar.
  ///
  /// In zh, this message translates to:
  /// **'裁剪头像'**
  String get authCropAvatar;

  /// No description provided for @authAvatarUpdated.
  ///
  /// In zh, this message translates to:
  /// **'头像已更新'**
  String get authAvatarUpdated;

  /// No description provided for @authAvatarUploadFailed.
  ///
  /// In zh, this message translates to:
  /// **'头像上传失败，请重试'**
  String get authAvatarUploadFailed;

  /// No description provided for @authNoChangesToSave.
  ///
  /// In zh, this message translates to:
  /// **'没有需要保存的修改'**
  String get authNoChangesToSave;

  /// No description provided for @authSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存'**
  String get authSaved;

  /// No description provided for @authSaveFailedRetry.
  ///
  /// In zh, this message translates to:
  /// **'保存失败，请重试'**
  String get authSaveFailedRetry;

  /// No description provided for @authSaveFailedCheckInput.
  ///
  /// In zh, this message translates to:
  /// **'保存失败，请检查输入后重试'**
  String get authSaveFailedCheckInput;

  /// No description provided for @authEditAccountTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑个人信息'**
  String get authEditAccountTitle;

  /// No description provided for @authTapChangeAvatar.
  ///
  /// In zh, this message translates to:
  /// **'点击更换头像'**
  String get authTapChangeAvatar;

  /// No description provided for @authUsernameLabel.
  ///
  /// In zh, this message translates to:
  /// **'用户名 *'**
  String get authUsernameLabel;

  /// No description provided for @authUsernameLength.
  ///
  /// In zh, this message translates to:
  /// **'用户名长度需为 3-50 个字符'**
  String get authUsernameLength;

  /// No description provided for @authNickname.
  ///
  /// In zh, this message translates to:
  /// **'昵称'**
  String get authNickname;

  /// No description provided for @authNicknameMaxLength.
  ///
  /// In zh, this message translates to:
  /// **'昵称不能超过 50 个字符'**
  String get authNicknameMaxLength;

  /// No description provided for @authEditEmailInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的邮箱地址'**
  String get authEditEmailInvalid;

  /// No description provided for @authPhoneInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的手机号'**
  String get authPhoneInvalid;

  /// No description provided for @authRegion.
  ///
  /// In zh, this message translates to:
  /// **'所在地区'**
  String get authRegion;

  /// No description provided for @authChangePasswordOptional.
  ///
  /// In zh, this message translates to:
  /// **'修改密码（可选）'**
  String get authChangePasswordOptional;

  /// No description provided for @authCurrentPassword.
  ///
  /// In zh, this message translates to:
  /// **'当前密码'**
  String get authCurrentPassword;

  /// No description provided for @authCurrentPasswordRequired.
  ///
  /// In zh, this message translates to:
  /// **'修改密码需提供当前密码'**
  String get authCurrentPasswordRequired;

  /// No description provided for @authNewPassword.
  ///
  /// In zh, this message translates to:
  /// **'新密码（至少 6 个字符）'**
  String get authNewPassword;

  /// No description provided for @authNewPasswordMinLength.
  ///
  /// In zh, this message translates to:
  /// **'新密码至少 6 个字符'**
  String get authNewPasswordMinLength;

  /// No description provided for @authConfirmNewPassword.
  ///
  /// In zh, this message translates to:
  /// **'确认新密码'**
  String get authConfirmNewPassword;

  /// No description provided for @authPasswordsDoNotMatch.
  ///
  /// In zh, this message translates to:
  /// **'两次输入的新密码不一致'**
  String get authPasswordsDoNotMatch;

  /// No description provided for @authSaving.
  ///
  /// In zh, this message translates to:
  /// **'保存中...'**
  String get authSaving;

  /// No description provided for @profileTitle.
  ///
  /// In zh, this message translates to:
  /// **'个人中心'**
  String get profileTitle;

  /// No description provided for @profileAnonymousUser.
  ///
  /// In zh, this message translates to:
  /// **'用户'**
  String get profileAnonymousUser;

  /// No description provided for @profileSettings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get profileSettings;

  /// No description provided for @profileLanguage.
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get profileLanguage;

  /// No description provided for @profileRegionalFormat.
  ///
  /// In zh, this message translates to:
  /// **'区域格式'**
  String get profileRegionalFormat;

  /// No description provided for @profileStartupPage.
  ///
  /// In zh, this message translates to:
  /// **'启动时起始页'**
  String get profileStartupPage;

  /// No description provided for @profileStartupPageHome.
  ///
  /// In zh, this message translates to:
  /// **'推荐'**
  String get profileStartupPageHome;

  /// No description provided for @profileStartupPagePrices.
  ///
  /// In zh, this message translates to:
  /// **'计价'**
  String get profileStartupPagePrices;

  /// No description provided for @profileStartupPageRecipes.
  ///
  /// In zh, this message translates to:
  /// **'菜谱'**
  String get profileStartupPageRecipes;

  /// No description provided for @profileDefaultCurrency.
  ///
  /// In zh, this message translates to:
  /// **'默认币种'**
  String get profileDefaultCurrency;

  /// No description provided for @profileFollowRegion.
  ///
  /// In zh, this message translates to:
  /// **'跟随所在地区'**
  String get profileFollowRegion;

  /// No description provided for @profileDefaultCalcScope.
  ///
  /// In zh, this message translates to:
  /// **'默认计算范围'**
  String get profileDefaultCalcScope;

  /// No description provided for @profileCalcScopeAll.
  ///
  /// In zh, this message translates to:
  /// **'全部地区'**
  String get profileCalcScopeAll;

  /// No description provided for @profileCalcScopeCountry.
  ///
  /// In zh, this message translates to:
  /// **'国家/地区'**
  String get profileCalcScopeCountry;

  /// No description provided for @profileCalcScopeProvince.
  ///
  /// In zh, this message translates to:
  /// **'省份'**
  String get profileCalcScopeProvince;

  /// No description provided for @profileCalcScopeCity.
  ///
  /// In zh, this message translates to:
  /// **'城市'**
  String get profileCalcScopeCity;

  /// No description provided for @profileCalcScopeCounty.
  ///
  /// In zh, this message translates to:
  /// **'区县'**
  String get profileCalcScopeCounty;

  /// No description provided for @profileCustomCalcScopes.
  ///
  /// In zh, this message translates to:
  /// **'自定义计算范围'**
  String get profileCustomCalcScopes;

  /// No description provided for @profileCustomCalcScopesSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'组合多个地区参与成本计算'**
  String get profileCustomCalcScopesSubtitle;

  /// No description provided for @calcScopeListTitle.
  ///
  /// In zh, this message translates to:
  /// **'自定义计算范围'**
  String get calcScopeListTitle;

  /// No description provided for @calcScopeAdd.
  ///
  /// In zh, this message translates to:
  /// **'新建范围'**
  String get calcScopeAdd;

  /// No description provided for @calcScopeEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑范围'**
  String get calcScopeEdit;

  /// No description provided for @calcScopeNameLabel.
  ///
  /// In zh, this message translates to:
  /// **'范围名称'**
  String get calcScopeNameLabel;

  /// No description provided for @calcScopeNameHint.
  ///
  /// In zh, this message translates to:
  /// **'如：老家周边'**
  String get calcScopeNameHint;

  /// No description provided for @calcScopeNameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入范围名称'**
  String get calcScopeNameRequired;

  /// No description provided for @calcScopeRegionsLabel.
  ///
  /// In zh, this message translates to:
  /// **'已选地区（可混合层级）'**
  String get calcScopeRegionsLabel;

  /// No description provided for @calcScopeAddRegion.
  ///
  /// In zh, this message translates to:
  /// **'添加当前地区'**
  String get calcScopeAddRegion;

  /// No description provided for @calcScopeRegionAdded.
  ///
  /// In zh, this message translates to:
  /// **'已添加'**
  String get calcScopeRegionAdded;

  /// No description provided for @calcScopeNoRegion.
  ///
  /// In zh, this message translates to:
  /// **'尚未选择地区'**
  String get calcScopeNoRegion;

  /// No description provided for @calcScopeEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'还没有自定义范围'**
  String get calcScopeEmptyTitle;

  /// No description provided for @calcScopeEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'点击右下角按钮新建一个范围'**
  String get calcScopeEmptySubtitle;

  /// No description provided for @calcScopeDefaultBadge.
  ///
  /// In zh, this message translates to:
  /// **'默认'**
  String get calcScopeDefaultBadge;

  /// No description provided for @calcScopeSetDefault.
  ///
  /// In zh, this message translates to:
  /// **'设为默认计算范围'**
  String get calcScopeSetDefault;

  /// No description provided for @calcScopeDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除自定义范围'**
  String get calcScopeDeleteTitle;

  /// No description provided for @calcScopeDeleteMessage.
  ///
  /// In zh, this message translates to:
  /// **'确定删除「{name}」吗？使用该范围的默认设置将回退。'**
  String calcScopeDeleteMessage(Object name);

  /// No description provided for @calcScopeSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存'**
  String get calcScopeSaved;

  /// No description provided for @calcScopeDeleted.
  ///
  /// In zh, this message translates to:
  /// **'已删除'**
  String get calcScopeDeleted;

  /// No description provided for @calcScopeDefaultSet.
  ///
  /// In zh, this message translates to:
  /// **'已设为默认计算范围'**
  String get calcScopeDefaultSet;

  /// No description provided for @calcScopeRegionRequired.
  ///
  /// In zh, this message translates to:
  /// **'至少选择一个地区'**
  String get calcScopeRegionRequired;

  /// No description provided for @calcScopeMoreActions.
  ///
  /// In zh, this message translates to:
  /// **'更多操作'**
  String get calcScopeMoreActions;

  /// No description provided for @calcScopeOperationFailed.
  ///
  /// In zh, this message translates to:
  /// **'操作失败，请重试'**
  String get calcScopeOperationFailed;

  /// No description provided for @profileUnitPreferences.
  ///
  /// In zh, this message translates to:
  /// **'单位偏好'**
  String get profileUnitPreferences;

  /// No description provided for @profileNutritionGoals.
  ///
  /// In zh, this message translates to:
  /// **'营养目标'**
  String get profileNutritionGoals;

  /// No description provided for @profileSaveButtonPosition.
  ///
  /// In zh, this message translates to:
  /// **'保存按钮位置'**
  String get profileSaveButtonPosition;

  /// No description provided for @saveButtonPositionTop.
  ///
  /// In zh, this message translates to:
  /// **'右上角'**
  String get saveButtonPositionTop;

  /// No description provided for @saveButtonPositionBottom.
  ///
  /// In zh, this message translates to:
  /// **'页面下方'**
  String get saveButtonPositionBottom;

  /// No description provided for @saveButtonPositionHint.
  ///
  /// In zh, this message translates to:
  /// **'仅保存在本机，不影响其他设备'**
  String get saveButtonPositionHint;

  /// No description provided for @saveButtonPositionDuoRailNote.
  ///
  /// In zh, this message translates to:
  /// **'如果显示了侧边栏，则无论选哪项，保存按钮都固定在侧边栏上部分。'**
  String get saveButtonPositionDuoRailNote;

  /// No description provided for @profileMyData.
  ///
  /// In zh, this message translates to:
  /// **'我的数据'**
  String get profileMyData;

  /// No description provided for @profileMyProposals.
  ///
  /// In zh, this message translates to:
  /// **'我的提议'**
  String get profileMyProposals;

  /// No description provided for @profileMyPlaces.
  ///
  /// In zh, this message translates to:
  /// **'我的地点'**
  String get profileMyPlaces;

  /// No description provided for @profileLogout.
  ///
  /// In zh, this message translates to:
  /// **'退出登录'**
  String get profileLogout;

  /// No description provided for @localeOptionZhCN.
  ///
  /// In zh, this message translates to:
  /// **'中文 (中国)'**
  String get localeOptionZhCN;

  /// No description provided for @localeOptionEnUS.
  ///
  /// In zh, this message translates to:
  /// **'English (United States)'**
  String get localeOptionEnUS;

  /// No description provided for @localeOptionAr.
  ///
  /// In zh, this message translates to:
  /// **'العربية'**
  String get localeOptionAr;

  /// No description provided for @formatOptionFollowLanguage.
  ///
  /// In zh, this message translates to:
  /// **'Follow language'**
  String get formatOptionFollowLanguage;

  /// No description provided for @formatOptionZhCN.
  ///
  /// In zh, this message translates to:
  /// **'Chinese (China)'**
  String get formatOptionZhCN;

  /// No description provided for @formatOptionZhTW.
  ///
  /// In zh, this message translates to:
  /// **'Chinese (Taiwan)'**
  String get formatOptionZhTW;

  /// No description provided for @formatOptionEnUS.
  ///
  /// In zh, this message translates to:
  /// **'English (United States)'**
  String get formatOptionEnUS;

  /// No description provided for @formatOptionEnGB.
  ///
  /// In zh, this message translates to:
  /// **'English (United Kingdom)'**
  String get formatOptionEnGB;

  /// No description provided for @formatOptionJaJP.
  ///
  /// In zh, this message translates to:
  /// **'Japanese (Japan)'**
  String get formatOptionJaJP;

  /// No description provided for @formatOptionDeDE.
  ///
  /// In zh, this message translates to:
  /// **'German (Germany)'**
  String get formatOptionDeDE;

  /// No description provided for @formatOptionIdID.
  ///
  /// In zh, this message translates to:
  /// **'Indonesian (Indonesia)'**
  String get formatOptionIdID;

  /// No description provided for @formatOptionArEG.
  ///
  /// In zh, this message translates to:
  /// **'Arabic (Egypt)'**
  String get formatOptionArEG;

  /// No description provided for @profileCurrencyNameCNY.
  ///
  /// In zh, this message translates to:
  /// **'人民币'**
  String get profileCurrencyNameCNY;

  /// No description provided for @profileCurrencyNameUSD.
  ///
  /// In zh, this message translates to:
  /// **'美元'**
  String get profileCurrencyNameUSD;

  /// No description provided for @profileCurrencyNameEUR.
  ///
  /// In zh, this message translates to:
  /// **'欧元'**
  String get profileCurrencyNameEUR;

  /// No description provided for @profileCurrencyNameGBP.
  ///
  /// In zh, this message translates to:
  /// **'英镑'**
  String get profileCurrencyNameGBP;

  /// No description provided for @profileCurrencyNameJPY.
  ///
  /// In zh, this message translates to:
  /// **'日元'**
  String get profileCurrencyNameJPY;

  /// No description provided for @profileCurrencyNameHKD.
  ///
  /// In zh, this message translates to:
  /// **'港币'**
  String get profileCurrencyNameHKD;

  /// No description provided for @profileCurrencyNameKRW.
  ///
  /// In zh, this message translates to:
  /// **'韩元'**
  String get profileCurrencyNameKRW;

  /// No description provided for @profileCurrencyNameSGD.
  ///
  /// In zh, this message translates to:
  /// **'新加坡元'**
  String get profileCurrencyNameSGD;

  /// No description provided for @profileCurrencyNameAUD.
  ///
  /// In zh, this message translates to:
  /// **'澳大利亚元'**
  String get profileCurrencyNameAUD;

  /// No description provided for @profileCurrencyNameCAD.
  ///
  /// In zh, this message translates to:
  /// **'加拿大元'**
  String get profileCurrencyNameCAD;

  /// No description provided for @profileCurrencyNameTWD.
  ///
  /// In zh, this message translates to:
  /// **'新台币'**
  String get profileCurrencyNameTWD;

  /// No description provided for @profileCurrencyNameTHB.
  ///
  /// In zh, this message translates to:
  /// **'泰铢'**
  String get profileCurrencyNameTHB;

  /// No description provided for @profileCurrencyNameMYR.
  ///
  /// In zh, this message translates to:
  /// **'马来西亚林吉特'**
  String get profileCurrencyNameMYR;

  /// No description provided for @profileCurrencyNameVND.
  ///
  /// In zh, this message translates to:
  /// **'越南盾'**
  String get profileCurrencyNameVND;

  /// No description provided for @profileCurrencyNameRUB.
  ///
  /// In zh, this message translates to:
  /// **'俄罗斯卢布'**
  String get profileCurrencyNameRUB;

  /// No description provided for @profileCurrencyNameAED.
  ///
  /// In zh, this message translates to:
  /// **'阿联酋迪拉姆'**
  String get profileCurrencyNameAED;

  /// No description provided for @profileCurrencyNameBGN.
  ///
  /// In zh, this message translates to:
  /// **'保加利亚列弗'**
  String get profileCurrencyNameBGN;

  /// No description provided for @profileCurrencyNameBRL.
  ///
  /// In zh, this message translates to:
  /// **'巴西雷亚尔'**
  String get profileCurrencyNameBRL;

  /// No description provided for @profileCurrencyNameCHF.
  ///
  /// In zh, this message translates to:
  /// **'瑞士法郎'**
  String get profileCurrencyNameCHF;

  /// No description provided for @profileCurrencyNameCZK.
  ///
  /// In zh, this message translates to:
  /// **'捷克克朗'**
  String get profileCurrencyNameCZK;

  /// No description provided for @profileCurrencyNameDKK.
  ///
  /// In zh, this message translates to:
  /// **'丹麦克朗'**
  String get profileCurrencyNameDKK;

  /// No description provided for @profileCurrencyNameHUF.
  ///
  /// In zh, this message translates to:
  /// **'匈牙利福林'**
  String get profileCurrencyNameHUF;

  /// No description provided for @profileCurrencyNameIDR.
  ///
  /// In zh, this message translates to:
  /// **'印度尼西亚盾'**
  String get profileCurrencyNameIDR;

  /// No description provided for @profileCurrencyNameILS.
  ///
  /// In zh, this message translates to:
  /// **'以色列新谢克尔'**
  String get profileCurrencyNameILS;

  /// No description provided for @profileCurrencyNameINR.
  ///
  /// In zh, this message translates to:
  /// **'印度卢比'**
  String get profileCurrencyNameINR;

  /// No description provided for @profileCurrencyNameISK.
  ///
  /// In zh, this message translates to:
  /// **'冰岛克朗'**
  String get profileCurrencyNameISK;

  /// No description provided for @profileCurrencyNameMXN.
  ///
  /// In zh, this message translates to:
  /// **'墨西哥比索'**
  String get profileCurrencyNameMXN;

  /// No description provided for @profileCurrencyNameNOK.
  ///
  /// In zh, this message translates to:
  /// **'挪威克朗'**
  String get profileCurrencyNameNOK;

  /// No description provided for @profileCurrencyNameNZD.
  ///
  /// In zh, this message translates to:
  /// **'新西兰元'**
  String get profileCurrencyNameNZD;

  /// No description provided for @profileCurrencyNamePHP.
  ///
  /// In zh, this message translates to:
  /// **'菲律宾比索'**
  String get profileCurrencyNamePHP;

  /// No description provided for @profileCurrencyNamePLN.
  ///
  /// In zh, this message translates to:
  /// **'波兰兹罗提'**
  String get profileCurrencyNamePLN;

  /// No description provided for @profileCurrencyNameRON.
  ///
  /// In zh, this message translates to:
  /// **'罗马尼亚列伊'**
  String get profileCurrencyNameRON;

  /// No description provided for @profileCurrencyNameSEK.
  ///
  /// In zh, this message translates to:
  /// **'瑞典克朗'**
  String get profileCurrencyNameSEK;

  /// No description provided for @profileCurrencyNameTRY.
  ///
  /// In zh, this message translates to:
  /// **'土耳其里拉'**
  String get profileCurrencyNameTRY;

  /// No description provided for @profileCurrencyNameZAR.
  ///
  /// In zh, this message translates to:
  /// **'南非兰特'**
  String get profileCurrencyNameZAR;

  /// No description provided for @commonDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get commonEdit;

  /// No description provided for @commonRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get commonRetry;

  /// No description provided for @commonLoading.
  ///
  /// In zh, this message translates to:
  /// **'加载中...'**
  String get commonLoading;

  /// No description provided for @commonEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无数据'**
  String get commonEmptyTitle;

  /// No description provided for @commonClose.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get commonClose;

  /// No description provided for @commonAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加'**
  String get commonAdd;

  /// No description provided for @commonApply.
  ///
  /// In zh, this message translates to:
  /// **'应用'**
  String get commonApply;

  /// No description provided for @commonApplying.
  ///
  /// In zh, this message translates to:
  /// **'应用中...'**
  String get commonApplying;

  /// No description provided for @commonReset.
  ///
  /// In zh, this message translates to:
  /// **'重置'**
  String get commonReset;

  /// No description provided for @commonDone.
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get commonDone;

  /// No description provided for @commonSaveFailedRetry.
  ///
  /// In zh, this message translates to:
  /// **'保存失败，请重试'**
  String get commonSaveFailedRetry;

  /// No description provided for @commonSaving.
  ///
  /// In zh, this message translates to:
  /// **'保存中...'**
  String get commonSaving;

  /// No description provided for @commonSubmittedPendingReview.
  ///
  /// In zh, this message translates to:
  /// **'已提交，待管理员审核'**
  String get commonSubmittedPendingReview;

  /// No description provided for @commonListSeparator.
  ///
  /// In zh, this message translates to:
  /// **'、'**
  String get commonListSeparator;

  /// No description provided for @navHome.
  ///
  /// In zh, this message translates to:
  /// **'推荐'**
  String get navHome;

  /// No description provided for @navPrices.
  ///
  /// In zh, this message translates to:
  /// **'计价'**
  String get navPrices;

  /// No description provided for @navRecipes.
  ///
  /// In zh, this message translates to:
  /// **'菜谱'**
  String get navRecipes;

  /// No description provided for @navIngredients.
  ///
  /// In zh, this message translates to:
  /// **'原料'**
  String get navIngredients;

  /// No description provided for @navProducts.
  ///
  /// In zh, this message translates to:
  /// **'商品'**
  String get navProducts;

  /// No description provided for @navMerchants.
  ///
  /// In zh, this message translates to:
  /// **'商家'**
  String get navMerchants;

  /// No description provided for @navProfile.
  ///
  /// In zh, this message translates to:
  /// **'我的'**
  String get navProfile;

  /// No description provided for @navMore.
  ///
  /// In zh, this message translates to:
  /// **'更多'**
  String get navMore;

  /// No description provided for @navFavorites.
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get navFavorites;

  /// No description provided for @shortcutRecordPrice.
  ///
  /// In zh, this message translates to:
  /// **'计价'**
  String get shortcutRecordPrice;

  /// No description provided for @shortcutDailyRecommendation.
  ///
  /// In zh, this message translates to:
  /// **'每日推荐'**
  String get shortcutDailyRecommendation;

  /// No description provided for @shortcutRecipes.
  ///
  /// In zh, this message translates to:
  /// **'菜谱'**
  String get shortcutRecipes;

  /// No description provided for @aliasAddHelper.
  ///
  /// In zh, this message translates to:
  /// **'输入后点击 + 添加'**
  String get aliasAddHelper;

  /// No description provided for @aliasAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加'**
  String get aliasAdd;

  /// No description provided for @regionSelect.
  ///
  /// In zh, this message translates to:
  /// **'请选择'**
  String get regionSelect;

  /// No description provided for @regionCountry.
  ///
  /// In zh, this message translates to:
  /// **'国家/地区'**
  String get regionCountry;

  /// No description provided for @regionProvince.
  ///
  /// In zh, this message translates to:
  /// **'省份'**
  String get regionProvince;

  /// No description provided for @regionCity.
  ///
  /// In zh, this message translates to:
  /// **'城市'**
  String get regionCity;

  /// No description provided for @regionCounty.
  ///
  /// In zh, this message translates to:
  /// **'区县'**
  String get regionCounty;

  /// No description provided for @calcContextTooltip.
  ///
  /// In zh, this message translates to:
  /// **'地区/计算范围/币种'**
  String get calcContextTooltip;

  /// No description provided for @calcContextTitle.
  ///
  /// In zh, this message translates to:
  /// **'地区 / 计算范围 / 币种'**
  String get calcContextTitle;

  /// No description provided for @calcAppliedForSession.
  ///
  /// In zh, this message translates to:
  /// **'已应用（当前会话生效）'**
  String get calcAppliedForSession;

  /// No description provided for @calcApplyFailed.
  ///
  /// In zh, this message translates to:
  /// **'应用失败，请重试'**
  String get calcApplyFailed;

  /// No description provided for @calcResetToPersonal.
  ///
  /// In zh, this message translates to:
  /// **'重置为个人配置'**
  String get calcResetToPersonal;

  /// No description provided for @pendingModificationReview.
  ///
  /// In zh, this message translates to:
  /// **'修改待管理员审核：{modifications}'**
  String pendingModificationReview(Object modifications);

  /// No description provided for @pendingDeletionReview.
  ///
  /// In zh, this message translates to:
  /// **'删除待管理员审核：{deletions}'**
  String pendingDeletionReview(Object deletions);

  /// No description provided for @pendingCombinedReview.
  ///
  /// In zh, this message translates to:
  /// **'待管理员审核：修改{modifications}、删除{deletions}'**
  String pendingCombinedReview(Object modifications, Object deletions);

  /// No description provided for @merchantPricesTitle.
  ///
  /// In zh, this message translates to:
  /// **'各商家价格'**
  String get merchantPricesTitle;

  /// No description provided for @merchantLowest.
  ///
  /// In zh, this message translates to:
  /// **'最低'**
  String get merchantLowest;

  /// No description provided for @includeComputed.
  ///
  /// In zh, this message translates to:
  /// **'含替代/从属'**
  String get includeComputed;

  /// No description provided for @computedPrice.
  ///
  /// In zh, this message translates to:
  /// **'替代/从属折算'**
  String get computedPrice;

  /// No description provided for @computedSourceFallback.
  ///
  /// In zh, this message translates to:
  /// **'回退/替代关系'**
  String get computedSourceFallback;

  /// No description provided for @computedSourceNameMatch.
  ///
  /// In zh, this message translates to:
  /// **'同名商品匹配'**
  String get computedSourceNameMatch;

  /// No description provided for @computedSourceRecipe.
  ///
  /// In zh, this message translates to:
  /// **'半成品制作菜谱'**
  String get computedSourceRecipe;

  /// No description provided for @computedSourceContains.
  ///
  /// In zh, this message translates to:
  /// **'从属子食材聚合'**
  String get computedSourceContains;

  /// No description provided for @originalDirectPrice.
  ///
  /// In zh, this message translates to:
  /// **'原直接价'**
  String get originalDirectPrice;

  /// No description provided for @chartOverall.
  ///
  /// In zh, this message translates to:
  /// **'综合'**
  String get chartOverall;

  /// No description provided for @chartByMerchant.
  ///
  /// In zh, this message translates to:
  /// **'按商家'**
  String get chartByMerchant;

  /// No description provided for @nutritionTitle.
  ///
  /// In zh, this message translates to:
  /// **'营养成分'**
  String get nutritionTitle;

  /// No description provided for @nutritionPerBase.
  ///
  /// In zh, this message translates to:
  /// **'（每{base}）'**
  String nutritionPerBase(Object base);

  /// No description provided for @nutritionBasis.
  ///
  /// In zh, this message translates to:
  /// **'营养基准'**
  String get nutritionBasis;

  /// No description provided for @nutritionBasisHint.
  ///
  /// In zh, this message translates to:
  /// **'可按包装标签填；单位支持自定义单位（如 1 袋 = 250 g）'**
  String get nutritionBasisHint;

  /// No description provided for @nutritionNoData.
  ///
  /// In zh, this message translates to:
  /// **'暂无营养数据'**
  String get nutritionNoData;

  /// No description provided for @nutritionNoDataHint.
  ///
  /// In zh, this message translates to:
  /// **'点击右上角「编辑」添加'**
  String get nutritionNoDataHint;

  /// No description provided for @nutritionNutrient.
  ///
  /// In zh, this message translates to:
  /// **'营养素'**
  String get nutritionNutrient;

  /// No description provided for @nutritionQuantity.
  ///
  /// In zh, this message translates to:
  /// **'数量'**
  String get nutritionQuantity;

  /// No description provided for @nutritionUnit.
  ///
  /// In zh, this message translates to:
  /// **'单位'**
  String get nutritionUnit;

  /// No description provided for @nutritionCollapse.
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get nutritionCollapse;

  /// No description provided for @nutritionExpand.
  ///
  /// In zh, this message translates to:
  /// **'展开 +{count} 项'**
  String nutritionExpand(String count);

  /// No description provided for @nutritionNrvExplanation.
  ///
  /// In zh, this message translates to:
  /// **'NRV = 营养素参考值百分比'**
  String get nutritionNrvExplanation;

  /// No description provided for @nutritionEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑营养成分'**
  String get nutritionEditTitle;

  /// No description provided for @nutritionClearCustom.
  ///
  /// In zh, this message translates to:
  /// **'清空自定义'**
  String get nutritionClearCustom;

  /// No description provided for @nutritionManualEdit.
  ///
  /// In zh, this message translates to:
  /// **'手动编辑'**
  String get nutritionManualEdit;

  /// No description provided for @nutritionConfirmMatch.
  ///
  /// In zh, this message translates to:
  /// **'确认匹配'**
  String get nutritionConfirmMatch;

  /// No description provided for @nutritionConfirmMatchDescription.
  ///
  /// In zh, this message translates to:
  /// **'将清空当前营养数据并写入所选 USDA 食材的营养数据，此操作不可撤销。是否继续？'**
  String get nutritionConfirmMatchDescription;

  /// No description provided for @nutritionConfirmWrite.
  ///
  /// In zh, this message translates to:
  /// **'确认写入'**
  String get nutritionConfirmWrite;

  /// No description provided for @nutritionUsdaLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'USDA 数据加载失败'**
  String get nutritionUsdaLoadFailed;

  /// No description provided for @nutritionAtLeastOne.
  ///
  /// In zh, this message translates to:
  /// **'请至少填写一项营养素'**
  String get nutritionAtLeastOne;

  /// No description provided for @nutritionBackToList.
  ///
  /// In zh, this message translates to:
  /// **'返回列表'**
  String get nutritionBackToList;

  /// No description provided for @nutritionSearchLabel.
  ///
  /// In zh, this message translates to:
  /// **'搜索（原文/译文任意命中）'**
  String get nutritionSearchLabel;

  /// No description provided for @nutritionUsdaSearchPrompt.
  ///
  /// In zh, this message translates to:
  /// **'输入关键词搜索 USDA 食材'**
  String get nutritionUsdaSearchPrompt;

  /// No description provided for @nutritionUsdaResultDetail.
  ///
  /// In zh, this message translates to:
  /// **'{description} · {dataType} · {nutrientCount} 项营养素'**
  String nutritionUsdaResultDetail(
      Object description, Object dataType, String nutrientCount);

  /// No description provided for @nutritionAddNutrient.
  ///
  /// In zh, this message translates to:
  /// **'添加营养素'**
  String get nutritionAddNutrient;

  /// No description provided for @nutritionNutrientEnergy.
  ///
  /// In zh, this message translates to:
  /// **'能量'**
  String get nutritionNutrientEnergy;

  /// No description provided for @nutritionNutrientProtein.
  ///
  /// In zh, this message translates to:
  /// **'蛋白质'**
  String get nutritionNutrientProtein;

  /// No description provided for @nutritionNutrientFat.
  ///
  /// In zh, this message translates to:
  /// **'脂肪'**
  String get nutritionNutrientFat;

  /// No description provided for @nutritionNutrientCarbohydrate.
  ///
  /// In zh, this message translates to:
  /// **'碳水化合物'**
  String get nutritionNutrientCarbohydrate;

  /// No description provided for @nutritionNutrientDietaryFiber.
  ///
  /// In zh, this message translates to:
  /// **'膳食纤维'**
  String get nutritionNutrientDietaryFiber;

  /// No description provided for @nutritionNutrientSodium.
  ///
  /// In zh, this message translates to:
  /// **'钠'**
  String get nutritionNutrientSodium;

  /// No description provided for @nutritionNutrientPotassium.
  ///
  /// In zh, this message translates to:
  /// **'钾'**
  String get nutritionNutrientPotassium;

  /// No description provided for @nutritionNutrientCalcium.
  ///
  /// In zh, this message translates to:
  /// **'钙'**
  String get nutritionNutrientCalcium;

  /// No description provided for @nutritionNutrientIron.
  ///
  /// In zh, this message translates to:
  /// **'铁'**
  String get nutritionNutrientIron;

  /// No description provided for @nutritionNutrientZinc.
  ///
  /// In zh, this message translates to:
  /// **'锌'**
  String get nutritionNutrientZinc;

  /// No description provided for @nutritionNutrientPhosphorus.
  ///
  /// In zh, this message translates to:
  /// **'磷'**
  String get nutritionNutrientPhosphorus;

  /// No description provided for @nutritionNutrientMagnesium.
  ///
  /// In zh, this message translates to:
  /// **'镁'**
  String get nutritionNutrientMagnesium;

  /// No description provided for @nutritionNutrientVitaminA.
  ///
  /// In zh, this message translates to:
  /// **'维生素A'**
  String get nutritionNutrientVitaminA;

  /// No description provided for @nutritionNutrientVitaminC.
  ///
  /// In zh, this message translates to:
  /// **'维生素C'**
  String get nutritionNutrientVitaminC;

  /// No description provided for @nutritionNutrientVitaminB1.
  ///
  /// In zh, this message translates to:
  /// **'维生素B1'**
  String get nutritionNutrientVitaminB1;

  /// No description provided for @nutritionNutrientVitaminB2.
  ///
  /// In zh, this message translates to:
  /// **'维生素B2'**
  String get nutritionNutrientVitaminB2;

  /// No description provided for @nutritionNutrientVitaminB6.
  ///
  /// In zh, this message translates to:
  /// **'维生素B6'**
  String get nutritionNutrientVitaminB6;

  /// No description provided for @nutritionNutrientVitaminB12.
  ///
  /// In zh, this message translates to:
  /// **'维生素B12'**
  String get nutritionNutrientVitaminB12;

  /// No description provided for @nutritionNutrientVitaminD.
  ///
  /// In zh, this message translates to:
  /// **'维生素D'**
  String get nutritionNutrientVitaminD;

  /// No description provided for @nutritionNutrientVitaminE.
  ///
  /// In zh, this message translates to:
  /// **'维生素E'**
  String get nutritionNutrientVitaminE;

  /// No description provided for @nutritionNutrientVitaminK.
  ///
  /// In zh, this message translates to:
  /// **'维生素K'**
  String get nutritionNutrientVitaminK;

  /// No description provided for @nutritionNutrientFolate.
  ///
  /// In zh, this message translates to:
  /// **'叶酸'**
  String get nutritionNutrientFolate;

  /// No description provided for @nutritionNutrientNiacin.
  ///
  /// In zh, this message translates to:
  /// **'烟酸'**
  String get nutritionNutrientNiacin;

  /// No description provided for @nutritionNutrientCholesterol.
  ///
  /// In zh, this message translates to:
  /// **'胆固醇'**
  String get nutritionNutrientCholesterol;

  /// No description provided for @nutritionNutrientSaturatedFat.
  ///
  /// In zh, this message translates to:
  /// **'饱和脂肪'**
  String get nutritionNutrientSaturatedFat;

  /// No description provided for @nutritionNutrientSugar.
  ///
  /// In zh, this message translates to:
  /// **'糖'**
  String get nutritionNutrientSugar;

  /// No description provided for @nutritionFromProductsTooltip.
  ///
  /// In zh, this message translates to:
  /// **'原料未记录该营养素，按其下 {count} 个商品的营养信息加权平均计算'**
  String nutritionFromProductsTooltip(int count);

  /// No description provided for @nutritionNutrientTransFat.
  ///
  /// In zh, this message translates to:
  /// **'反式脂肪'**
  String get nutritionNutrientTransFat;

  /// No description provided for @nutritionNutrientMonounsaturatedFat.
  ///
  /// In zh, this message translates to:
  /// **'单不饱和脂肪'**
  String get nutritionNutrientMonounsaturatedFat;

  /// No description provided for @nutritionNutrientPolyunsaturatedFat.
  ///
  /// In zh, this message translates to:
  /// **'多不饱和脂肪'**
  String get nutritionNutrientPolyunsaturatedFat;

  /// No description provided for @entityLinksTitle.
  ///
  /// In zh, this message translates to:
  /// **'关联与换算'**
  String get entityLinksTitle;

  /// No description provided for @entityLinksToSection.
  ///
  /// In zh, this message translates to:
  /// **'关联对象'**
  String get entityLinksToSection;

  /// No description provided for @entityLinksTargetType.
  ///
  /// In zh, this message translates to:
  /// **'对象类型'**
  String get entityLinksTargetType;

  /// No description provided for @entityLinksTargetPlaceholder.
  ///
  /// In zh, this message translates to:
  /// **'选择商品/原料'**
  String get entityLinksTargetPlaceholder;

  /// No description provided for @entityLinksUnitsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'没有可用单位，请先在「单位与密度」中添加'**
  String get entityLinksUnitsEmpty;

  /// No description provided for @entityLinksConversionSection.
  ///
  /// In zh, this message translates to:
  /// **'换算关系'**
  String get entityLinksConversionSection;

  /// No description provided for @entityLinksSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存失败，请重试'**
  String get entityLinksSaveFailed;

  /// No description provided for @entityLinksSelectTargetFirst.
  ///
  /// In zh, this message translates to:
  /// **'先选择关联对象'**
  String get entityLinksSelectTargetFirst;

  /// No description provided for @entityLinksHint.
  ///
  /// In zh, this message translates to:
  /// **'关联不会合并商品/原料；有直接价格时仍用直接价格，缺价时按等式折算。例：1 提 = 5 包；3 kg 鲜香菇 = 1 kg 干香菇。'**
  String get entityLinksHint;

  /// No description provided for @entityLinksAdd.
  ///
  /// In zh, this message translates to:
  /// **'关联'**
  String get entityLinksAdd;

  /// No description provided for @entityLinksAddTitle.
  ///
  /// In zh, this message translates to:
  /// **'添加关联'**
  String get entityLinksAddTitle;

  /// No description provided for @entityLinksEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有关联。点「关联」添加一条换算，例如「1 提 五连包 = 5 包 单包」。'**
  String get entityLinksEmpty;

  /// No description provided for @entityLinksSaved.
  ///
  /// In zh, this message translates to:
  /// **'关联已保存'**
  String get entityLinksSaved;

  /// No description provided for @entityLinksDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除关联'**
  String get entityLinksDelete;

  /// No description provided for @entityLinksDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定删除这条关联吗？删除后不再按该等式折算。'**
  String get entityLinksDeleteConfirm;

  /// No description provided for @entityLinksDeleted.
  ///
  /// In zh, this message translates to:
  /// **'关联已删除'**
  String get entityLinksDeleted;

  /// No description provided for @entityLinksPending.
  ///
  /// In zh, this message translates to:
  /// **'待审'**
  String get entityLinksPending;

  /// No description provided for @entityLinksEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑关联'**
  String get entityLinksEdit;

  /// No description provided for @entityLinksReadOnlyScope.
  ///
  /// In zh, this message translates to:
  /// **'所属原料「{name}」的关联（只读）'**
  String entityLinksReadOnlyScope(Object name);

  /// No description provided for @entityLinksCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前'**
  String get entityLinksCurrent;

  /// No description provided for @entityLinksProduct.
  ///
  /// In zh, this message translates to:
  /// **'商品'**
  String get entityLinksProduct;

  /// No description provided for @entityLinksIngredient.
  ///
  /// In zh, this message translates to:
  /// **'原料'**
  String get entityLinksIngredient;

  /// No description provided for @entityLinksSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索商品/原料'**
  String get entityLinksSearch;

  /// No description provided for @entityLinksQuantity.
  ///
  /// In zh, this message translates to:
  /// **'数量'**
  String get entityLinksQuantity;

  /// No description provided for @entityLinksUnit.
  ///
  /// In zh, this message translates to:
  /// **'单位'**
  String get entityLinksUnit;

  /// No description provided for @entityLinksPreview.
  ///
  /// In zh, this message translates to:
  /// **'预览'**
  String get entityLinksPreview;

  /// No description provided for @entityLinksNote.
  ///
  /// In zh, this message translates to:
  /// **'说明（可选）'**
  String get entityLinksNote;

  /// No description provided for @entityLinksNoPrice.
  ///
  /// In zh, this message translates to:
  /// **'对方暂无价格，仅保存换算关系。'**
  String get entityLinksNoPrice;

  /// No description provided for @entityLinksUnresolvable.
  ///
  /// In zh, this message translates to:
  /// **'无法折算到克：请先给「{unit}」或「{other}」设置单位重量。'**
  String entityLinksUnresolvable(Object unit, Object other);

  /// No description provided for @entityLinksTargetRequired.
  ///
  /// In zh, this message translates to:
  /// **'请选择要关联的商品/原料'**
  String get entityLinksTargetRequired;

  /// No description provided for @entityLinksQuantityInvalid.
  ///
  /// In zh, this message translates to:
  /// **'两边的数量都必须大于 0'**
  String get entityLinksQuantityInvalid;

  /// No description provided for @entityLinksUnitRequired.
  ///
  /// In zh, this message translates to:
  /// **'两边的单位都不能为空'**
  String get entityLinksUnitRequired;

  /// No description provided for @unitsScreenTitle.
  ///
  /// In zh, this message translates to:
  /// **'单位与密度'**
  String get unitsScreenTitle;

  /// No description provided for @unitsScreenTitleWithName.
  ///
  /// In zh, this message translates to:
  /// **'{name} · 单位密度'**
  String unitsScreenTitleWithName(Object name);

  /// No description provided for @unitsCustomTab.
  ///
  /// In zh, this message translates to:
  /// **'自定义单位'**
  String get unitsCustomTab;

  /// No description provided for @unitsDensityTab.
  ///
  /// In zh, this message translates to:
  /// **'密度'**
  String get unitsDensityTab;

  /// No description provided for @unitsAddTitle.
  ///
  /// In zh, this message translates to:
  /// **'添加单位'**
  String get unitsAddTitle;

  /// No description provided for @unitsEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑单位'**
  String get unitsEditTitle;

  /// No description provided for @unitsNameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入单位名称'**
  String get unitsNameRequired;

  /// No description provided for @unitsNameLabel.
  ///
  /// In zh, this message translates to:
  /// **'单位名称 *'**
  String get unitsNameLabel;

  /// No description provided for @unitsConversionLabel.
  ///
  /// In zh, this message translates to:
  /// **'换算系数（1单位 = ? 个）'**
  String get unitsConversionLabel;

  /// No description provided for @unitsWeightLabel.
  ///
  /// In zh, this message translates to:
  /// **'单重（g/个）'**
  String get unitsWeightLabel;

  /// No description provided for @unitsSetDefault.
  ///
  /// In zh, this message translates to:
  /// **'设为默认单位'**
  String get unitsSetDefault;

  /// No description provided for @unitsSave.
  ///
  /// In zh, this message translates to:
  /// **'保存单位'**
  String get unitsSave;

  /// No description provided for @unitsUnmappedTitle.
  ///
  /// In zh, this message translates to:
  /// **'待配置单位（默认 100 g）'**
  String get unitsUnmappedTitle;

  /// No description provided for @unitsUnmappedUsage.
  ///
  /// In zh, this message translates to:
  /// **'{unit}（{count}次）'**
  String unitsUnmappedUsage(Object unit, String count);

  /// No description provided for @unitsConversionDetail.
  ///
  /// In zh, this message translates to:
  /// **'1 {unit} = {factor} 个'**
  String unitsConversionDetail(Object unit, Object factor);

  /// No description provided for @unitsWeightDetail.
  ///
  /// In zh, this message translates to:
  /// **'{weight} g / 个'**
  String unitsWeightDetail(Object weight);

  /// No description provided for @unitsVolumeLabel.
  ///
  /// In zh, this message translates to:
  /// **'单位容量 (mL)'**
  String get unitsVolumeLabel;

  /// No description provided for @unitsVolumeDetail.
  ///
  /// In zh, this message translates to:
  /// **'{volume} mL（≈{grams} g）'**
  String unitsVolumeDetail(Object volume, Object grams);

  /// No description provided for @unitsVolumeDensityHint.
  ///
  /// In zh, this message translates to:
  /// **'按当前密度 {density} g/mL 折算 ≈ {grams} g；未设置密度时按水密度估算'**
  String unitsVolumeDensityHint(Object density, Object grams);

  /// No description provided for @unitsVolumeDensityHintEmpty.
  ///
  /// In zh, this message translates to:
  /// **'填写每单位体积后显示折算重量'**
  String get unitsVolumeDensityHintEmpty;

  /// No description provided for @unitsWeightValueLabel.
  ///
  /// In zh, this message translates to:
  /// **'量'**
  String get unitsWeightValueLabel;

  /// No description provided for @unitsWeightUnitLabel.
  ///
  /// In zh, this message translates to:
  /// **'单位'**
  String get unitsWeightUnitLabel;

  /// No description provided for @unitsWeightUnitDefault.
  ///
  /// In zh, this message translates to:
  /// **'默认（克）'**
  String get unitsWeightUnitDefault;

  /// No description provided for @unitsCustomUnitInherited.
  ///
  /// In zh, this message translates to:
  /// **'{name}（继承自原料）'**
  String unitsCustomUnitInherited(Object name);

  /// No description provided for @unitsCustomUnitOption.
  ///
  /// In zh, this message translates to:
  /// **'{name}（自定义单位）'**
  String unitsCustomUnitOption(Object name);

  /// No description provided for @unitsQuantityChain.
  ///
  /// In zh, this message translates to:
  /// **'1 {unit} = {amount} {weightUnit}'**
  String unitsQuantityChain(Object unit, Object amount, Object weightUnit);

  /// No description provided for @unitsQuantityVolumeChain.
  ///
  /// In zh, this message translates to:
  /// **'1 {unit} = {amount} {weightUnit}（≈ {grams} g）'**
  String unitsQuantityVolumeChain(
      Object unit, Object amount, Object weightUnit, Object grams);

  /// No description provided for @unitsSelfReference.
  ///
  /// In zh, this message translates to:
  /// **'自定义单位不能引用自身'**
  String get unitsSelfReference;

  /// No description provided for @unitsReferenceMissing.
  ///
  /// In zh, this message translates to:
  /// **'引用的自定义单位不存在'**
  String get unitsReferenceMissing;

  /// No description provided for @unitsDensityPresets.
  ///
  /// In zh, this message translates to:
  /// **'常见液体密度（kg/m³）'**
  String get unitsDensityPresets;

  /// No description provided for @unitsPresetWater.
  ///
  /// In zh, this message translates to:
  /// **'水'**
  String get unitsPresetWater;

  /// No description provided for @unitsPresetMilk.
  ///
  /// In zh, this message translates to:
  /// **'牛奶'**
  String get unitsPresetMilk;

  /// No description provided for @unitsPresetCookingOil.
  ///
  /// In zh, this message translates to:
  /// **'食用油'**
  String get unitsPresetCookingOil;

  /// No description provided for @unitsPresetSoySauce.
  ///
  /// In zh, this message translates to:
  /// **'酱油'**
  String get unitsPresetSoySauce;

  /// No description provided for @unitsPresetHoney.
  ///
  /// In zh, this message translates to:
  /// **'蜂蜜'**
  String get unitsPresetHoney;

  /// No description provided for @unitsDefault.
  ///
  /// In zh, this message translates to:
  /// **'默认'**
  String get unitsDefault;

  /// No description provided for @unitsPendingReview.
  ///
  /// In zh, this message translates to:
  /// **'待审'**
  String get unitsPendingReview;

  /// No description provided for @unitsDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除单位'**
  String get unitsDeleteTitle;

  /// No description provided for @unitsDeleteMessage.
  ///
  /// In zh, this message translates to:
  /// **'确定删除「{unit}」吗？'**
  String unitsDeleteMessage(Object unit);

  /// No description provided for @unitsDensityRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效密度'**
  String get unitsDensityRequired;

  /// No description provided for @densityAddTitle.
  ///
  /// In zh, this message translates to:
  /// **'添加密度'**
  String get densityAddTitle;

  /// No description provided for @densityLabel.
  ///
  /// In zh, this message translates to:
  /// **'密度（kg/m³）*'**
  String get densityLabel;

  /// No description provided for @densityConditionLabel.
  ///
  /// In zh, this message translates to:
  /// **'状态描述（如：切块 / 压碎，可选）'**
  String get densityConditionLabel;

  /// No description provided for @densitySave.
  ///
  /// In zh, this message translates to:
  /// **'保存密度'**
  String get densitySave;

  /// No description provided for @densityDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除密度'**
  String get densityDeleteTitle;

  /// No description provided for @densityDeleteMessage.
  ///
  /// In zh, this message translates to:
  /// **'确定删除该密度记录吗？'**
  String get densityDeleteMessage;

  /// No description provided for @priceEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑价格记录'**
  String get priceEditTitle;

  /// No description provided for @priceRecordTitle.
  ///
  /// In zh, this message translates to:
  /// **'记录价格'**
  String get priceRecordTitle;

  /// No description provided for @priceMerchantLabel.
  ///
  /// In zh, this message translates to:
  /// **'商家'**
  String get priceMerchantLabel;

  /// No description provided for @priceProductLabel.
  ///
  /// In zh, this message translates to:
  /// **'商品'**
  String get priceProductLabel;

  /// No description provided for @priceProductRequired.
  ///
  /// In zh, this message translates to:
  /// **'请选择商品'**
  String get priceProductRequired;

  /// No description provided for @priceLabel.
  ///
  /// In zh, this message translates to:
  /// **'价格'**
  String get priceLabel;

  /// No description provided for @priceCurrencyLabel.
  ///
  /// In zh, this message translates to:
  /// **'币种'**
  String get priceCurrencyLabel;

  /// No description provided for @priceQuantityLabel.
  ///
  /// In zh, this message translates to:
  /// **'数量'**
  String get priceQuantityLabel;

  /// No description provided for @priceUnitLabel.
  ///
  /// In zh, this message translates to:
  /// **'单位'**
  String get priceUnitLabel;

  /// No description provided for @priceIncludeInSpending.
  ///
  /// In zh, this message translates to:
  /// **'计入支出'**
  String get priceIncludeInSpending;

  /// No description provided for @priceIncludeInSpendingDescription.
  ///
  /// In zh, this message translates to:
  /// **'表示此价格记录来自实际购买，将用于支出计算'**
  String get priceIncludeInSpendingDescription;

  /// No description provided for @priceRecordedAt.
  ///
  /// In zh, this message translates to:
  /// **'记录时间'**
  String get priceRecordedAt;

  /// No description provided for @priceNotesLabel.
  ///
  /// In zh, this message translates to:
  /// **'备注'**
  String get priceNotesLabel;

  /// No description provided for @priceNotesHint.
  ///
  /// In zh, this message translates to:
  /// **'备注（可选）'**
  String get priceNotesHint;

  /// No description provided for @priceValidRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的价格'**
  String get priceValidRequired;

  /// No description provided for @priceQuantityRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的数量'**
  String get priceQuantityRequired;

  /// No description provided for @priceSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索商品…'**
  String get priceSearchHint;

  /// No description provided for @priceMoreActions.
  ///
  /// In zh, this message translates to:
  /// **'更多操作'**
  String get priceMoreActions;

  /// No description provided for @priceDeleteRecordMessage.
  ///
  /// In zh, this message translates to:
  /// **'确定删除「{name}」{price} 的记录吗？'**
  String priceDeleteRecordMessage(Object name, Object price);

  /// No description provided for @priceListEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'点击右下角按钮记下第一笔价格'**
  String get priceListEmptySubtitle;

  /// No description provided for @priceFilterTitle.
  ///
  /// In zh, this message translates to:
  /// **'筛选条件'**
  String get priceFilterTitle;

  /// No description provided for @priceFilterAllMerchants.
  ///
  /// In zh, this message translates to:
  /// **'全部商家'**
  String get priceFilterAllMerchants;

  /// No description provided for @priceFilterRecordType.
  ///
  /// In zh, this message translates to:
  /// **'记录类型'**
  String get priceFilterRecordType;

  /// No description provided for @priceRecordTypePurchase.
  ///
  /// In zh, this message translates to:
  /// **'购买'**
  String get priceRecordTypePurchase;

  /// No description provided for @priceRecordTypePrice.
  ///
  /// In zh, this message translates to:
  /// **'比价'**
  String get priceRecordTypePrice;

  /// No description provided for @priceFilterDateRange.
  ///
  /// In zh, this message translates to:
  /// **'日期范围'**
  String get priceFilterDateRange;

  /// No description provided for @priceFilterStart.
  ///
  /// In zh, this message translates to:
  /// **'开始'**
  String get priceFilterStart;

  /// No description provided for @priceFilterEnd.
  ///
  /// In zh, this message translates to:
  /// **'结束'**
  String get priceFilterEnd;

  /// No description provided for @priceAddRecordTitle.
  ///
  /// In zh, this message translates to:
  /// **'新增价格记录'**
  String get priceAddRecordTitle;

  /// No description provided for @priceProductNameLabel.
  ///
  /// In zh, this message translates to:
  /// **'商品名称'**
  String get priceProductNameLabel;

  /// No description provided for @priceProductNameHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索或输入新商品名'**
  String get priceProductNameHint;

  /// No description provided for @priceScanProductTooltip.
  ///
  /// In zh, this message translates to:
  /// **'扫码识别商品'**
  String get priceScanProductTooltip;

  /// No description provided for @priceBarcodeNotFoundTitle.
  ///
  /// In zh, this message translates to:
  /// **'未找到本地商品'**
  String get priceBarcodeNotFoundTitle;

  /// No description provided for @priceNameLabel.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get priceNameLabel;

  /// No description provided for @priceBarcodeLookupFailed.
  ///
  /// In zh, this message translates to:
  /// **'条码查询失败，请重试'**
  String get priceBarcodeLookupFailed;

  /// No description provided for @priceBarcodeSearching.
  ///
  /// In zh, this message translates to:
  /// **'正在查询商品信息…'**
  String get priceBarcodeSearching;

  /// No description provided for @priceNoProductFoundCreate.
  ///
  /// In zh, this message translates to:
  /// **'未找到「{name}」，点此新增商品'**
  String priceNoProductFoundCreate(String name);

  /// No description provided for @quickFillTitle.
  ///
  /// In zh, this message translates to:
  /// **'快速填写'**
  String get quickFillTitle;

  /// No description provided for @quickFillSelectMerchant.
  ///
  /// In zh, this message translates to:
  /// **'选择商家'**
  String get quickFillSelectMerchant;

  /// No description provided for @quickFillMerchantSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索或选择商家'**
  String get quickFillMerchantSearchHint;

  /// No description provided for @quickFillNoHistoryProducts.
  ///
  /// In zh, this message translates to:
  /// **'暂无历史商品'**
  String get quickFillNoHistoryProducts;

  /// No description provided for @quickFillNewProduct.
  ///
  /// In zh, this message translates to:
  /// **'新商品'**
  String get quickFillNewProduct;

  /// No description provided for @quickFillProductHeader.
  ///
  /// In zh, this message translates to:
  /// **'商品'**
  String get quickFillProductHeader;

  /// No description provided for @quickFillUnitPriceHeader.
  ///
  /// In zh, this message translates to:
  /// **'单价'**
  String get quickFillUnitPriceHeader;

  /// No description provided for @quickFillSaveAll.
  ///
  /// In zh, this message translates to:
  /// **'保存所有价格'**
  String get quickFillSaveAll;

  /// No description provided for @quickFillSavedCount.
  ///
  /// In zh, this message translates to:
  /// **'已保存 {count} 条记录'**
  String quickFillSavedCount(Object count);

  /// No description provided for @pricePasteImportTooltip.
  ///
  /// In zh, this message translates to:
  /// **'粘贴导入'**
  String get pricePasteImportTooltip;

  /// No description provided for @pricePasteImportTitle.
  ///
  /// In zh, this message translates to:
  /// **'粘贴导入价格'**
  String get pricePasteImportTitle;

  /// No description provided for @priceCopyTemplate.
  ///
  /// In zh, this message translates to:
  /// **'复制模板'**
  String get priceCopyTemplate;

  /// No description provided for @priceTemplateCopied.
  ///
  /// In zh, this message translates to:
  /// **'已复制模板'**
  String get priceTemplateCopied;

  /// No description provided for @pricePasteTextLabel.
  ///
  /// In zh, this message translates to:
  /// **'粘贴价格文本\n（每行一条，格式：名称 价格[/单位]）'**
  String get pricePasteTextLabel;

  /// No description provided for @pricePasteHint.
  ///
  /// In zh, this message translates to:
  /// **'芹菜 1.88\n芽菇 4/袋\n嫩豆腐 5.18/kg\n土豆粉 2.5/200g'**
  String get pricePasteHint;

  /// No description provided for @priceParseAndMatch.
  ///
  /// In zh, this message translates to:
  /// **'解析并匹配'**
  String get priceParseAndMatch;

  /// No description provided for @pricePasteSummary.
  ///
  /// In zh, this message translates to:
  /// **'已匹配 {matched} · 待处理 {unmatched} · 无法识别 {invalid}'**
  String pricePasteSummary(Object matched, Object unmatched, Object invalid);

  /// No description provided for @pricePasteImporting.
  ///
  /// In zh, this message translates to:
  /// **'正在导入 {current}/{total}…'**
  String pricePasteImporting(Object current, Object total);

  /// No description provided for @pricePasteImportAll.
  ///
  /// In zh, this message translates to:
  /// **'全部导入（{count} 条）'**
  String pricePasteImportAll(Object count);

  /// No description provided for @pricePasteImportComplete.
  ///
  /// In zh, this message translates to:
  /// **'导入完成：成功 {success} 条，失败 {fail} 条'**
  String pricePasteImportComplete(Object success, Object fail);

  /// No description provided for @pricePasteFailures.
  ///
  /// In zh, this message translates to:
  /// **'失败：{items}'**
  String pricePasteFailures(Object items);

  /// No description provided for @pricePasteErrorEmptyLine.
  ///
  /// In zh, this message translates to:
  /// **'空行'**
  String get pricePasteErrorEmptyLine;

  /// No description provided for @pricePasteErrorCommentLine.
  ///
  /// In zh, this message translates to:
  /// **'注释行'**
  String get pricePasteErrorCommentLine;

  /// No description provided for @pricePasteErrorUnrecognized.
  ///
  /// In zh, this message translates to:
  /// **'格式无法识别'**
  String get pricePasteErrorUnrecognized;

  /// No description provided for @pricePasteErrorEmptyName.
  ///
  /// In zh, this message translates to:
  /// **'商品名为空'**
  String get pricePasteErrorEmptyName;

  /// No description provided for @pricePasteErrorInvalidPrice.
  ///
  /// In zh, this message translates to:
  /// **'价格无效'**
  String get pricePasteErrorInvalidPrice;

  /// No description provided for @pricePasteInvalidLine.
  ///
  /// In zh, this message translates to:
  /// **'（{error}）'**
  String pricePasteInvalidLine(Object error);

  /// No description provided for @pricePasteInvalidNamedLine.
  ///
  /// In zh, this message translates to:
  /// **'{name}（{error}）'**
  String pricePasteInvalidNamedLine(Object name, Object error);

  /// No description provided for @pricePasteLinkExisting.
  ///
  /// In zh, this message translates to:
  /// **'关联已有商品'**
  String get pricePasteLinkExisting;

  /// No description provided for @pricePasteLinkIngredient.
  ///
  /// In zh, this message translates to:
  /// **'关联到原料'**
  String get pricePasteLinkIngredient;

  /// No description provided for @pricePasteSearchIngredients.
  ///
  /// In zh, this message translates to:
  /// **'搜索原料…'**
  String get pricePasteSearchIngredients;

  /// No description provided for @pricePasteCreateSameIngredientProduct.
  ///
  /// In zh, this message translates to:
  /// **'创建同名原料 + 商品'**
  String get pricePasteCreateSameIngredientProduct;

  /// No description provided for @ingredientCategoryGrains.
  ///
  /// In zh, this message translates to:
  /// **'谷物'**
  String get ingredientCategoryGrains;

  /// No description provided for @ingredientCategoryVegetables.
  ///
  /// In zh, this message translates to:
  /// **'蔬菜'**
  String get ingredientCategoryVegetables;

  /// No description provided for @ingredientCategoryFruits.
  ///
  /// In zh, this message translates to:
  /// **'水果'**
  String get ingredientCategoryFruits;

  /// No description provided for @ingredientCategoryMeat.
  ///
  /// In zh, this message translates to:
  /// **'肉类'**
  String get ingredientCategoryMeat;

  /// No description provided for @ingredientCategorySeafood.
  ///
  /// In zh, this message translates to:
  /// **'海鲜'**
  String get ingredientCategorySeafood;

  /// No description provided for @ingredientCategoryEggs.
  ///
  /// In zh, this message translates to:
  /// **'蛋类'**
  String get ingredientCategoryEggs;

  /// No description provided for @ingredientCategoryDairy.
  ///
  /// In zh, this message translates to:
  /// **'乳制品'**
  String get ingredientCategoryDairy;

  /// No description provided for @ingredientCategorySoy.
  ///
  /// In zh, this message translates to:
  /// **'豆制品'**
  String get ingredientCategorySoy;

  /// No description provided for @ingredientCategorySeasoning.
  ///
  /// In zh, this message translates to:
  /// **'调味品'**
  String get ingredientCategorySeasoning;

  /// No description provided for @ingredientCategoryOil.
  ///
  /// In zh, this message translates to:
  /// **'油脂'**
  String get ingredientCategoryOil;

  /// No description provided for @ingredientCategoryNuts.
  ///
  /// In zh, this message translates to:
  /// **'坚果'**
  String get ingredientCategoryNuts;

  /// No description provided for @ingredientCategoryBeverages.
  ///
  /// In zh, this message translates to:
  /// **'饮品'**
  String get ingredientCategoryBeverages;

  /// No description provided for @ingredientCategoryOthers.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get ingredientCategoryOthers;

  /// No description provided for @journeyFilters.
  ///
  /// In zh, this message translates to:
  /// **'筛选'**
  String get journeyFilters;

  /// No description provided for @journeyConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定'**
  String get journeyConfirm;

  /// No description provided for @journeyClear.
  ///
  /// In zh, this message translates to:
  /// **'清除'**
  String get journeyClear;

  /// No description provided for @journeyRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get journeyRefresh;

  /// No description provided for @journeyRecordPrice.
  ///
  /// In zh, this message translates to:
  /// **'记录价格'**
  String get journeyRecordPrice;

  /// No description provided for @journeyLoadMore.
  ///
  /// In zh, this message translates to:
  /// **'加载更多'**
  String get journeyLoadMore;

  /// No description provided for @journeyUnknownMerchant.
  ///
  /// In zh, this message translates to:
  /// **'未知商家'**
  String get journeyUnknownMerchant;

  /// No description provided for @journeyBasicInformation.
  ///
  /// In zh, this message translates to:
  /// **'基本信息'**
  String get journeyBasicInformation;

  /// No description provided for @journeyLatestPrice.
  ///
  /// In zh, this message translates to:
  /// **'最新价格'**
  String get journeyLatestPrice;

  /// No description provided for @journeyNoPriceData.
  ///
  /// In zh, this message translates to:
  /// **'暂无价格数据'**
  String get journeyNoPriceData;

  /// No description provided for @journeyPriceRecords.
  ///
  /// In zh, this message translates to:
  /// **'价格记录'**
  String get journeyPriceRecords;

  /// No description provided for @journeyAddRecord.
  ///
  /// In zh, this message translates to:
  /// **'添加记录'**
  String get journeyAddRecord;

  /// No description provided for @journeyNoPriceRecords.
  ///
  /// In zh, this message translates to:
  /// **'暂无价格记录'**
  String get journeyNoPriceRecords;

  /// No description provided for @journeyCreatedAt.
  ///
  /// In zh, this message translates to:
  /// **'创建时间'**
  String get journeyCreatedAt;

  /// No description provided for @journeyUpdated.
  ///
  /// In zh, this message translates to:
  /// **'已更新'**
  String get journeyUpdated;

  /// No description provided for @journeyUpdateFailed.
  ///
  /// In zh, this message translates to:
  /// **'更新失败，请重试'**
  String get journeyUpdateFailed;

  /// No description provided for @journeyDeleted.
  ///
  /// In zh, this message translates to:
  /// **'已删除'**
  String get journeyDeleted;

  /// No description provided for @journeyDeleteFailed.
  ///
  /// In zh, this message translates to:
  /// **'删除失败，请重试'**
  String get journeyDeleteFailed;

  /// No description provided for @journeyDeleteRecordTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除记录'**
  String get journeyDeleteRecordTitle;

  /// No description provided for @journeyDeleteRecordMessage.
  ///
  /// In zh, this message translates to:
  /// **'确定删除「{name}」这条价格记录吗？'**
  String journeyDeleteRecordMessage(Object name);

  /// No description provided for @journeyDeleteThisRecordMessage.
  ///
  /// In zh, this message translates to:
  /// **'确定删除这条价格记录吗？'**
  String get journeyDeleteThisRecordMessage;

  /// No description provided for @journeyDeleteProductTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除商品'**
  String get journeyDeleteProductTitle;

  /// No description provided for @journeyDeleteProductMessage.
  ///
  /// In zh, this message translates to:
  /// **'确定删除商品「{name}」吗？'**
  String journeyDeleteProductMessage(Object name);

  /// No description provided for @journeyDeleteProposalSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'删除提议已提交，待管理员审核'**
  String get journeyDeleteProposalSubmitted;

  /// No description provided for @journeyProductDeleted.
  ///
  /// In zh, this message translates to:
  /// **'商品已删除'**
  String get journeyProductDeleted;

  /// No description provided for @journeyPendingNutrition.
  ///
  /// In zh, this message translates to:
  /// **'营养成分'**
  String get journeyPendingNutrition;

  /// No description provided for @journeyPendingCustomUnits.
  ///
  /// In zh, this message translates to:
  /// **'自定义单位'**
  String get journeyPendingCustomUnits;

  /// No description provided for @journeyPendingDensity.
  ///
  /// In zh, this message translates to:
  /// **'密度'**
  String get journeyPendingDensity;

  /// No description provided for @journeyPendingHierarchy.
  ///
  /// In zh, this message translates to:
  /// **'层级关系'**
  String get journeyPendingHierarchy;

  /// No description provided for @journeyBasicInfoSaved.
  ///
  /// In zh, this message translates to:
  /// **'基本信息已保存'**
  String get journeyBasicInfoSaved;

  /// No description provided for @journeyEditSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'修改已提交，待管理员审核'**
  String get journeyEditSubmitted;

  /// No description provided for @journeyRelatedProducts.
  ///
  /// In zh, this message translates to:
  /// **'关联商品'**
  String get journeyRelatedProducts;

  /// No description provided for @journeyNoRelatedProducts.
  ///
  /// In zh, this message translates to:
  /// **'暂无关联商品'**
  String get journeyNoRelatedProducts;

  /// No description provided for @journeyRelatedRecipes.
  ///
  /// In zh, this message translates to:
  /// **'相关菜谱'**
  String get journeyRelatedRecipes;

  /// No description provided for @journeyNoRelatedRecipes.
  ///
  /// In zh, this message translates to:
  /// **'暂无相关菜谱'**
  String get journeyNoRelatedRecipes;

  /// No description provided for @journeyUsage.
  ///
  /// In zh, this message translates to:
  /// **'用量 {usage}'**
  String journeyUsage(Object usage);

  /// No description provided for @journeyServings.
  ///
  /// In zh, this message translates to:
  /// **'{count} 份'**
  String journeyServings(String count);

  /// No description provided for @journeyNoHierarchy.
  ///
  /// In zh, this message translates to:
  /// **'暂无层级关系'**
  String get journeyNoHierarchy;

  /// No description provided for @journeyRelationStrength.
  ///
  /// In zh, this message translates to:
  /// **'强度：{value}'**
  String journeyRelationStrength(String value);

  /// No description provided for @journeyAdjustStrength.
  ///
  /// In zh, this message translates to:
  /// **'调整强度'**
  String get journeyAdjustStrength;

  /// No description provided for @ingredientDetailTitle.
  ///
  /// In zh, this message translates to:
  /// **'原料详情'**
  String get ingredientDetailTitle;

  /// No description provided for @ingredientPendingName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get ingredientPendingName;

  /// No description provided for @ingredientPendingCategory.
  ///
  /// In zh, this message translates to:
  /// **'分类'**
  String get ingredientPendingCategory;

  /// No description provided for @ingredientPendingAliases.
  ///
  /// In zh, this message translates to:
  /// **'别名'**
  String get ingredientPendingAliases;

  /// No description provided for @ingredientTitle.
  ///
  /// In zh, this message translates to:
  /// **'原料'**
  String get ingredientTitle;

  /// No description provided for @ingredientChip.
  ///
  /// In zh, this message translates to:
  /// **'原料'**
  String get ingredientChip;

  /// No description provided for @productChip.
  ///
  /// In zh, this message translates to:
  /// **'商品'**
  String get productChip;

  /// No description provided for @ingredientSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索原料...'**
  String get ingredientSearch;

  /// No description provided for @ingredientEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无原料'**
  String get ingredientEmptyTitle;

  /// No description provided for @ingredientEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'点击右下角按钮添加第一个原料'**
  String get ingredientEmptySubtitle;

  /// No description provided for @ingredientNoLinkedProducts.
  ///
  /// In zh, this message translates to:
  /// **'该原料暂无关联商品，请先添加商品'**
  String get ingredientNoLinkedProducts;

  /// No description provided for @ingredientPriceRecorded.
  ///
  /// In zh, this message translates to:
  /// **'价格已记录'**
  String get ingredientPriceRecorded;

  /// No description provided for @ingredientRecordPriceFailed.
  ///
  /// In zh, this message translates to:
  /// **'记录失败，请重试'**
  String get ingredientRecordPriceFailed;

  /// No description provided for @ingredientCategory.
  ///
  /// In zh, this message translates to:
  /// **'分类'**
  String get ingredientCategory;

  /// No description provided for @ingredientNoCategories.
  ///
  /// In zh, this message translates to:
  /// **'暂无分类'**
  String get ingredientNoCategories;

  /// No description provided for @ingredientSpecialConditions.
  ///
  /// In zh, this message translates to:
  /// **'特殊条件'**
  String get ingredientSpecialConditions;

  /// No description provided for @ingredientConditionNoPrice.
  ///
  /// In zh, this message translates to:
  /// **'没有维护过价格'**
  String get ingredientConditionNoPrice;

  /// No description provided for @ingredientConditionNoRecentPrice.
  ///
  /// In zh, this message translates to:
  /// **'近一个月所有商品均未维护过价格'**
  String get ingredientConditionNoRecentPrice;

  /// No description provided for @productConditionNoRecentPrice.
  ///
  /// In zh, this message translates to:
  /// **'近一个月未维护过价格'**
  String get productConditionNoRecentPrice;

  /// No description provided for @ingredientConditionNoNutrition.
  ///
  /// In zh, this message translates to:
  /// **'未配置营养成分'**
  String get ingredientConditionNoNutrition;

  /// No description provided for @ingredientConditionSinglePrice.
  ///
  /// In zh, this message translates to:
  /// **'仅有一条价格记录'**
  String get ingredientConditionSinglePrice;

  /// No description provided for @ingredientConditionSingleMerchant.
  ///
  /// In zh, this message translates to:
  /// **'仅有一家商家有其价格'**
  String get ingredientConditionSingleMerchant;

  /// No description provided for @ingredientConditionNoRecipe.
  ///
  /// In zh, this message translates to:
  /// **'无相关菜谱'**
  String get ingredientConditionNoRecipe;

  /// No description provided for @ingredientConditionNoProduct.
  ///
  /// In zh, this message translates to:
  /// **'无下属商品'**
  String get ingredientConditionNoProduct;

  /// No description provided for @ingredientMakingSource.
  ///
  /// In zh, this message translates to:
  /// **'制作来源'**
  String get ingredientMakingSource;

  /// No description provided for @ingredientMadeFrom.
  ///
  /// In zh, this message translates to:
  /// **'由「{name}」制作'**
  String ingredientMadeFrom(Object name);

  /// No description provided for @ingredientAddTitle.
  ///
  /// In zh, this message translates to:
  /// **'添加原料'**
  String get ingredientAddTitle;

  /// No description provided for @ingredientEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑原料'**
  String get ingredientEditTitle;

  /// No description provided for @ingredientName.
  ///
  /// In zh, this message translates to:
  /// **'原料名称'**
  String get ingredientName;

  /// No description provided for @ingredientAliases.
  ///
  /// In zh, this message translates to:
  /// **'别名'**
  String get ingredientAliases;

  /// No description provided for @ingredientUncategorized.
  ///
  /// In zh, this message translates to:
  /// **'未分类'**
  String get ingredientUncategorized;

  /// No description provided for @ingredientCategoriesLoading.
  ///
  /// In zh, this message translates to:
  /// **'分类加载中...'**
  String get ingredientCategoriesLoading;

  /// No description provided for @ingredientCategoriesLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'分类加载失败'**
  String get ingredientCategoriesLoadFailed;

  /// No description provided for @ingredientLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'原料加载失败，请重试'**
  String get ingredientLoadFailed;

  /// No description provided for @ingredientNameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入原料名称'**
  String get ingredientNameRequired;

  /// No description provided for @ingredientCreated.
  ///
  /// In zh, this message translates to:
  /// **'已创建原料'**
  String get ingredientCreated;

  /// No description provided for @ingredientManageRelations.
  ///
  /// In zh, this message translates to:
  /// **'关联原料关系'**
  String get ingredientManageRelations;

  /// No description provided for @ingredientRelationGraph.
  ///
  /// In zh, this message translates to:
  /// **'关系图'**
  String get ingredientRelationGraph;

  /// No description provided for @ingredientRelationList.
  ///
  /// In zh, this message translates to:
  /// **'关系列表'**
  String get ingredientRelationList;

  /// No description provided for @ingredientDeleteRelation.
  ///
  /// In zh, this message translates to:
  /// **'删除关系'**
  String get ingredientDeleteRelation;

  /// No description provided for @ingredientDeleteRelationMessage.
  ///
  /// In zh, this message translates to:
  /// **'确定删除这个层级关系吗？'**
  String get ingredientDeleteRelationMessage;

  /// No description provided for @ingredientSelectRelation.
  ///
  /// In zh, this message translates to:
  /// **'请选择关联原料'**
  String get ingredientSelectRelation;

  /// No description provided for @ingredientAddRelation.
  ///
  /// In zh, this message translates to:
  /// **'添加层级关系'**
  String get ingredientAddRelation;

  /// No description provided for @ingredientAdjustRelationStrength.
  ///
  /// In zh, this message translates to:
  /// **'调整关系强度'**
  String get ingredientAdjustRelationStrength;

  /// No description provided for @ingredientChangeToAddRelation.
  ///
  /// In zh, this message translates to:
  /// **'改为添加关系'**
  String get ingredientChangeToAddRelation;

  /// No description provided for @ingredientSearchRelation.
  ///
  /// In zh, this message translates to:
  /// **'搜索关联原料 *'**
  String get ingredientSearchRelation;

  /// No description provided for @ingredientRelationType.
  ///
  /// In zh, this message translates to:
  /// **'关系类型'**
  String get ingredientRelationType;

  /// No description provided for @ingredientSaveRelation.
  ///
  /// In zh, this message translates to:
  /// **'保存关系'**
  String get ingredientSaveRelation;

  /// No description provided for @ingredientRelationContains.
  ///
  /// In zh, this message translates to:
  /// **'包含'**
  String get ingredientRelationContains;

  /// No description provided for @ingredientRelationSubstitutable.
  ///
  /// In zh, this message translates to:
  /// **'可替代'**
  String get ingredientRelationSubstitutable;

  /// No description provided for @ingredientRelationFallback.
  ///
  /// In zh, this message translates to:
  /// **'回退'**
  String get ingredientRelationFallback;

  /// No description provided for @ingredientRelationFallbackName.
  ///
  /// In zh, this message translates to:
  /// **'原料 #{id}'**
  String ingredientRelationFallbackName(int id);

  /// No description provided for @productTitle.
  ///
  /// In zh, this message translates to:
  /// **'商品'**
  String get productTitle;

  /// No description provided for @productSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索商品...'**
  String get productSearch;

  /// No description provided for @productEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无商品'**
  String get productEmptyTitle;

  /// No description provided for @productEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'点击右下角按钮添加第一个商品'**
  String get productEmptySubtitle;

  /// No description provided for @productNoBrand.
  ///
  /// In zh, this message translates to:
  /// **'无品牌'**
  String get productNoBrand;

  /// No description provided for @productPriceRecorded.
  ///
  /// In zh, this message translates to:
  /// **'价格已记录'**
  String get productPriceRecorded;

  /// No description provided for @productLinkedIngredient.
  ///
  /// In zh, this message translates to:
  /// **'关联原料'**
  String get productLinkedIngredient;

  /// No description provided for @productIngredientCategory.
  ///
  /// In zh, this message translates to:
  /// **'原料分类'**
  String get productIngredientCategory;

  /// No description provided for @productBrand.
  ///
  /// In zh, this message translates to:
  /// **'品牌'**
  String get productBrand;

  /// No description provided for @productSpecialConditions.
  ///
  /// In zh, this message translates to:
  /// **'特殊条件'**
  String get productSpecialConditions;

  /// No description provided for @productAllIngredients.
  ///
  /// In zh, this message translates to:
  /// **'全部原料'**
  String get productAllIngredients;

  /// No description provided for @productAllBrands.
  ///
  /// In zh, this message translates to:
  /// **'全部品牌'**
  String get productAllBrands;

  /// No description provided for @productEditBasicInfo.
  ///
  /// In zh, this message translates to:
  /// **'编辑基本信息'**
  String get productEditBasicInfo;

  /// No description provided for @productAddTitle.
  ///
  /// In zh, this message translates to:
  /// **'添加商品'**
  String get productAddTitle;

  /// No description provided for @productEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑商品'**
  String get productEditTitle;

  /// No description provided for @productName.
  ///
  /// In zh, this message translates to:
  /// **'商品名称 *'**
  String get productName;

  /// No description provided for @productSearchIngredient.
  ///
  /// In zh, this message translates to:
  /// **'搜索并选择关联原料 *'**
  String get productSearchIngredient;

  /// No description provided for @productCreateSameName.
  ///
  /// In zh, this message translates to:
  /// **'新增对应原料'**
  String get productCreateSameName;

  /// No description provided for @productCreateSameNameHint.
  ///
  /// In zh, this message translates to:
  /// **'开启后可在下方填写原料名称、分类与别名；名称留空则与商品同名'**
  String get productCreateSameNameHint;

  /// No description provided for @productNewIngredientNameHint.
  ///
  /// In zh, this message translates to:
  /// **'留空则使用商品名称'**
  String get productNewIngredientNameHint;

  /// No description provided for @productBarcode.
  ///
  /// In zh, this message translates to:
  /// **'条码'**
  String get productBarcode;

  /// No description provided for @productScanBarcode.
  ///
  /// In zh, this message translates to:
  /// **'扫码输入条码'**
  String get productScanBarcode;

  /// No description provided for @productBarcodeNotFound.
  ///
  /// In zh, this message translates to:
  /// **'未找到该条码的商品信息，可手动填写'**
  String get productBarcodeNotFound;

  /// No description provided for @productBarcodeExists.
  ///
  /// In zh, this message translates to:
  /// **'该条码已属于商品「{name}」，无需重复创建'**
  String productBarcodeExists(String name);

  /// No description provided for @productTags.
  ///
  /// In zh, this message translates to:
  /// **'标签'**
  String get productTags;

  /// No description provided for @productLookupLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在查询商品信息…'**
  String get productLookupLoading;

  /// No description provided for @productLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'商品加载失败，请重试'**
  String get productLoadFailed;

  /// No description provided for @productNameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入商品名称'**
  String get productNameRequired;

  /// No description provided for @productSelectIngredientOrCreate.
  ///
  /// In zh, this message translates to:
  /// **'请选择关联的原料，或开启“新增对应原料”'**
  String get productSelectIngredientOrCreate;

  /// No description provided for @productCreateIngredientFailed.
  ///
  /// In zh, this message translates to:
  /// **'创建原料失败'**
  String get productCreateIngredientFailed;

  /// No description provided for @productCreated.
  ///
  /// In zh, this message translates to:
  /// **'已创建商品'**
  String get productCreated;

  /// No description provided for @productDraftUnitsButton.
  ///
  /// In zh, this message translates to:
  /// **'自定义单位'**
  String get productDraftUnitsButton;

  /// No description provided for @productDraftUnitsButtonCount.
  ///
  /// In zh, this message translates to:
  /// **'自定义单位（{count}）'**
  String productDraftUnitsButtonCount(int count);

  /// No description provided for @productDraftNutritionButton.
  ///
  /// In zh, this message translates to:
  /// **'营养信息'**
  String get productDraftNutritionButton;

  /// No description provided for @productDraftNutritionButtonCount.
  ///
  /// In zh, this message translates to:
  /// **'营养信息（{count}）'**
  String productDraftNutritionButtonCount(int count);

  /// No description provided for @productDraftSavedTogether.
  ///
  /// In zh, this message translates to:
  /// **'在这里填写，保存{target}时一并保存'**
  String productDraftSavedTogether(Object target);

  /// No description provided for @productDraftTargetProduct.
  ///
  /// In zh, this message translates to:
  /// **'商品'**
  String get productDraftTargetProduct;

  /// No description provided for @productDraftTargetIngredient.
  ///
  /// In zh, this message translates to:
  /// **'原料'**
  String get productDraftTargetIngredient;

  /// No description provided for @productDraftExtrasSaved.
  ///
  /// In zh, this message translates to:
  /// **'{target}已保存，并一并保存 {units} 个自定义单位、{nutrients} 项营养信息'**
  String productDraftExtrasSaved(Object target, int units, int nutrients);

  /// No description provided for @productDraftExtrasPending.
  ///
  /// In zh, this message translates to:
  /// **'{target}已保存；单位/营养信息已提交，待管理员审核'**
  String productDraftExtrasPending(Object target);

  /// No description provided for @productDraftUnitCycle.
  ///
  /// In zh, this message translates to:
  /// **'自定义单位存在循环引用，未保存：{names}'**
  String productDraftUnitCycle(Object names);

  /// No description provided for @productDraftUnitRefMissing.
  ///
  /// In zh, this message translates to:
  /// **'被引用的自定义单位未保存（可能待审核），已跳过：{names}'**
  String productDraftUnitRefMissing(Object names);

  /// No description provided for @productDraftUnitFailed.
  ///
  /// In zh, this message translates to:
  /// **'自定义单位「{name}」保存失败：{detail}'**
  String productDraftUnitFailed(Object name, Object detail);

  /// No description provided for @productDraftNutritionFailed.
  ///
  /// In zh, this message translates to:
  /// **'营养信息保存失败：{detail}'**
  String productDraftNutritionFailed(Object detail);

  /// No description provided for @productDanglingUnitsRetargeted.
  ///
  /// In zh, this message translates to:
  /// **'以下自定义单位引用的单位在新原料中不存在，已改用同名单位：{names}'**
  String productDanglingUnitsRetargeted(Object names);

  /// No description provided for @productDanglingUnitsRemoved.
  ///
  /// In zh, this message translates to:
  /// **'以下自定义单位引用的单位在新原料中不存在，已移除：{names}'**
  String productDanglingUnitsRemoved(Object names);

  /// No description provided for @productDanglingUnitsRemovePending.
  ///
  /// In zh, this message translates to:
  /// **'以下自定义单位引用的单位在新原料中不存在，已提交移除申请，待审核：{names}'**
  String productDanglingUnitsRemovePending(Object names);

  /// No description provided for @productDetailTitle.
  ///
  /// In zh, this message translates to:
  /// **'商品详情'**
  String get productDetailTitle;

  /// No description provided for @productPendingName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get productPendingName;

  /// No description provided for @productPendingBrand.
  ///
  /// In zh, this message translates to:
  /// **'品牌'**
  String get productPendingBrand;

  /// No description provided for @productPendingBarcode.
  ///
  /// In zh, this message translates to:
  /// **'条码'**
  String get productPendingBarcode;

  /// No description provided for @productPendingLinkedIngredient.
  ///
  /// In zh, this message translates to:
  /// **'关联原料'**
  String get productPendingLinkedIngredient;

  /// No description provided for @productPendingAliases.
  ///
  /// In zh, this message translates to:
  /// **'别名'**
  String get productPendingAliases;

  /// No description provided for @productPendingTags.
  ///
  /// In zh, this message translates to:
  /// **'标签'**
  String get productPendingTags;

  /// No description provided for @merchantTitle.
  ///
  /// In zh, this message translates to:
  /// **'商家'**
  String get merchantTitle;

  /// No description provided for @merchantDetailTitle.
  ///
  /// In zh, this message translates to:
  /// **'商家详情'**
  String get merchantDetailTitle;

  /// No description provided for @merchantAddTitle.
  ///
  /// In zh, this message translates to:
  /// **'添加商家'**
  String get merchantAddTitle;

  /// No description provided for @merchantEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑商家'**
  String get merchantEditTitle;

  /// No description provided for @merchantCreateButton.
  ///
  /// In zh, this message translates to:
  /// **'创建'**
  String get merchantCreateButton;

  /// No description provided for @merchantSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存'**
  String get merchantSaved;

  /// No description provided for @merchantCreated.
  ///
  /// In zh, this message translates to:
  /// **'已创建商家'**
  String get merchantCreated;

  /// No description provided for @merchantSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存失败：{error}'**
  String merchantSaveFailed(Object error);

  /// No description provided for @merchantSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索商家...'**
  String get merchantSearch;

  /// No description provided for @merchantNoAddress.
  ///
  /// In zh, this message translates to:
  /// **'暂无地址'**
  String get merchantNoAddress;

  /// No description provided for @merchantUnnamed.
  ///
  /// In zh, this message translates to:
  /// **'未命名商家'**
  String get merchantUnnamed;

  /// No description provided for @merchantShowMap.
  ///
  /// In zh, this message translates to:
  /// **'显示地图'**
  String get merchantShowMap;

  /// No description provided for @merchantHideMap.
  ///
  /// In zh, this message translates to:
  /// **'收起地图'**
  String get merchantHideMap;

  /// No description provided for @merchantShowClosed.
  ///
  /// In zh, this message translates to:
  /// **'显示已关闭商家'**
  String get merchantShowClosed;

  /// No description provided for @merchantShowOtherRegions.
  ///
  /// In zh, this message translates to:
  /// **'显示其他地区的商家'**
  String get merchantShowOtherRegions;

  /// No description provided for @merchantShowOtherRegionsHint.
  ///
  /// In zh, this message translates to:
  /// **'含全部地区，不受计算范围限制'**
  String get merchantShowOtherRegionsHint;

  /// No description provided for @favoritesAdd.
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get favoritesAdd;

  /// No description provided for @favoritesRemove.
  ///
  /// In zh, this message translates to:
  /// **'取消收藏'**
  String get favoritesRemove;

  /// No description provided for @favoritesRemoved.
  ///
  /// In zh, this message translates to:
  /// **'已取消收藏'**
  String get favoritesRemoved;

  /// No description provided for @favoritesAddFailed.
  ///
  /// In zh, this message translates to:
  /// **'收藏失败'**
  String get favoritesAddFailed;

  /// No description provided for @favoritesRemoveFailed.
  ///
  /// In zh, this message translates to:
  /// **'取消收藏失败'**
  String get favoritesRemoveFailed;

  /// No description provided for @favoritesOnlyFilter.
  ///
  /// In zh, this message translates to:
  /// **'仅看我的收藏'**
  String get favoritesOnlyFilter;

  /// No description provided for @favoritesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无收藏'**
  String get favoritesEmpty;

  /// No description provided for @favoritesTabIngredients.
  ///
  /// In zh, this message translates to:
  /// **'原料'**
  String get favoritesTabIngredients;

  /// No description provided for @favoritesTabProducts.
  ///
  /// In zh, this message translates to:
  /// **'商品'**
  String get favoritesTabProducts;

  /// No description provided for @favoritesTabRecipes.
  ///
  /// In zh, this message translates to:
  /// **'菜谱'**
  String get favoritesTabRecipes;

  /// No description provided for @favoritesTabMerchants.
  ///
  /// In zh, this message translates to:
  /// **'商家'**
  String get favoritesTabMerchants;

  /// No description provided for @merchantFavoritesOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅看我的收藏'**
  String get merchantFavoritesOnly;

  /// No description provided for @merchantNoMaintainedPrice.
  ///
  /// In zh, this message translates to:
  /// **'未维护过价格'**
  String get merchantNoMaintainedPrice;

  /// No description provided for @merchantFilterTitle.
  ///
  /// In zh, this message translates to:
  /// **'筛选条件'**
  String get merchantFilterTitle;

  /// No description provided for @merchantDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除商家'**
  String get merchantDeleteTitle;

  /// No description provided for @merchantDeleteMessage.
  ///
  /// In zh, this message translates to:
  /// **'确定删除商家「{name}」吗？'**
  String merchantDeleteMessage(Object name);

  /// No description provided for @merchantDeleted.
  ///
  /// In zh, this message translates to:
  /// **'已删除'**
  String get merchantDeleted;

  /// No description provided for @merchantFavorite.
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get merchantFavorite;

  /// No description provided for @merchantRemoveFavorite.
  ///
  /// In zh, this message translates to:
  /// **'取消收藏'**
  String get merchantRemoveFavorite;

  /// No description provided for @merchantLocateOnMap.
  ///
  /// In zh, this message translates to:
  /// **'在地图上定位'**
  String get merchantLocateOnMap;

  /// No description provided for @merchantNoLocationSet.
  ///
  /// In zh, this message translates to:
  /// **'未设置位置'**
  String get merchantNoLocationSet;

  /// No description provided for @merchantLocation.
  ///
  /// In zh, this message translates to:
  /// **'位置'**
  String get merchantLocation;

  /// No description provided for @merchantLocationPickerTitle.
  ///
  /// In zh, this message translates to:
  /// **'位置（点击地图选择，可选）'**
  String get merchantLocationPickerTitle;

  /// No description provided for @merchantIsOpen.
  ///
  /// In zh, this message translates to:
  /// **'营业中'**
  String get merchantIsOpen;

  /// No description provided for @merchantOpen.
  ///
  /// In zh, this message translates to:
  /// **'营业中'**
  String get merchantOpen;

  /// No description provided for @merchantClosed.
  ///
  /// In zh, this message translates to:
  /// **'已关闭'**
  String get merchantClosed;

  /// No description provided for @merchantStatus.
  ///
  /// In zh, this message translates to:
  /// **'营业状态'**
  String get merchantStatus;

  /// No description provided for @merchantNoFavoriteMerchants.
  ///
  /// In zh, this message translates to:
  /// **'暂无收藏商家'**
  String get merchantNoFavoriteMerchants;

  /// No description provided for @merchantNoFavoriteMerchantsHint.
  ///
  /// In zh, this message translates to:
  /// **'收藏的商家会显示在这里'**
  String get merchantNoFavoriteMerchantsHint;

  /// No description provided for @merchantNoMerchants.
  ///
  /// In zh, this message translates to:
  /// **'暂无商家'**
  String get merchantNoMerchants;

  /// No description provided for @merchantNoMerchantsHint.
  ///
  /// In zh, this message translates to:
  /// **'点击右下角按钮添加第一个商家'**
  String get merchantNoMerchantsHint;

  /// No description provided for @merchantName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get merchantName;

  /// No description provided for @merchantNameOptional.
  ///
  /// In zh, this message translates to:
  /// **'商家名称（可留空）'**
  String get merchantNameOptional;

  /// No description provided for @merchantAddress.
  ///
  /// In zh, this message translates to:
  /// **'地址'**
  String get merchantAddress;

  /// No description provided for @appleMapsMatches.
  ///
  /// In zh, this message translates to:
  /// **'苹果地图匹配'**
  String get appleMapsMatches;

  /// No description provided for @merchantDefaultCurrency.
  ///
  /// In zh, this message translates to:
  /// **'默认币种'**
  String get merchantDefaultCurrency;

  /// No description provided for @merchantCurrencyFollowRegion.
  ///
  /// In zh, this message translates to:
  /// **'跟随地区'**
  String get merchantCurrencyFollowRegion;

  /// No description provided for @merchantProductPrices.
  ///
  /// In zh, this message translates to:
  /// **'商品价格'**
  String get merchantProductPrices;

  /// No description provided for @merchantNoProductPrices.
  ///
  /// In zh, this message translates to:
  /// **'该商家暂无价格记录'**
  String get merchantNoProductPrices;

  /// No description provided for @mapLayerSwitch.
  ///
  /// In zh, this message translates to:
  /// **'切换底图'**
  String get mapLayerSwitch;

  /// No description provided for @mapLayerStandard.
  ///
  /// In zh, this message translates to:
  /// **'标准'**
  String get mapLayerStandard;

  /// No description provided for @mapLayerSatellite.
  ///
  /// In zh, this message translates to:
  /// **'卫星'**
  String get mapLayerSatellite;

  /// No description provided for @mapLayerAmap.
  ///
  /// In zh, this message translates to:
  /// **'高德'**
  String get mapLayerAmap;

  /// No description provided for @mapLayerTencent.
  ///
  /// In zh, this message translates to:
  /// **'腾讯'**
  String get mapLayerTencent;

  /// No description provided for @mapLayerOsm.
  ///
  /// In zh, this message translates to:
  /// **'OSM'**
  String get mapLayerOsm;

  /// No description provided for @mapAllMerchants.
  ///
  /// In zh, this message translates to:
  /// **'全部商家'**
  String get mapAllMerchants;

  /// No description provided for @mapChooseSavedPlace.
  ///
  /// In zh, this message translates to:
  /// **'选择常用地点'**
  String get mapChooseSavedPlace;

  /// No description provided for @mapClearLocation.
  ///
  /// In zh, this message translates to:
  /// **'清除定位'**
  String get mapClearLocation;

  /// No description provided for @mapLocateCurrentLocation.
  ///
  /// In zh, this message translates to:
  /// **'定位当前位置'**
  String get mapLocateCurrentLocation;

  /// No description provided for @mapLocateAndChoose.
  ///
  /// In zh, this message translates to:
  /// **'定位并选择当前位置'**
  String get mapLocateAndChoose;

  /// No description provided for @mapNoMerchantLocations.
  ///
  /// In zh, this message translates to:
  /// **'暂无商家位置'**
  String get mapNoMerchantLocations;

  /// No description provided for @mapNoMerchantLocationsHint.
  ///
  /// In zh, this message translates to:
  /// **'商家缺少坐标信息时无法在地图显示'**
  String get mapNoMerchantLocationsHint;

  /// No description provided for @mapLatitude.
  ///
  /// In zh, this message translates to:
  /// **'纬度'**
  String get mapLatitude;

  /// No description provided for @mapLongitude.
  ///
  /// In zh, this message translates to:
  /// **'经度'**
  String get mapLongitude;

  /// No description provided for @mapTapToPickLocation.
  ///
  /// In zh, this message translates to:
  /// **'点击地图选择位置'**
  String get mapTapToPickLocation;

  /// No description provided for @mapLocationServiceDisabled.
  ///
  /// In zh, this message translates to:
  /// **'定位服务未开启，请在系统设置中打开'**
  String get mapLocationServiceDisabled;

  /// No description provided for @mapLocationPermissionDenied.
  ///
  /// In zh, this message translates to:
  /// **'位置权限被拒绝'**
  String get mapLocationPermissionDenied;

  /// No description provided for @mapLocationPermissionDeniedForever.
  ///
  /// In zh, this message translates to:
  /// **'位置权限已被永久拒绝，请到系统设置中开启'**
  String get mapLocationPermissionDeniedForever;

  /// No description provided for @mapLocationTimeout.
  ///
  /// In zh, this message translates to:
  /// **'定位超时，请重试'**
  String get mapLocationTimeout;

  /// No description provided for @mapLocationFailed.
  ///
  /// In zh, this message translates to:
  /// **'定位失败，请重试'**
  String get mapLocationFailed;

  /// No description provided for @mapMerchantClosedSuffix.
  ///
  /// In zh, this message translates to:
  /// **'（已关闭）'**
  String get mapMerchantClosedSuffix;

  /// No description provided for @commonGotIt.
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get commonGotIt;

  /// No description provided for @homeTodayTitle.
  ///
  /// In zh, this message translates to:
  /// **'今日推荐'**
  String get homeTodayTitle;

  /// No description provided for @homeGenerating.
  ///
  /// In zh, this message translates to:
  /// **'正在生成今日推荐…'**
  String get homeGenerating;

  /// No description provided for @homeEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无推荐，点击刷新按钮生成今日推荐'**
  String get homeEmpty;

  /// No description provided for @mealsAiGenerated.
  ///
  /// In zh, this message translates to:
  /// **'AI 生成'**
  String get mealsAiGenerated;

  /// No description provided for @mealsChangeMeal.
  ///
  /// In zh, this message translates to:
  /// **'换整餐'**
  String get mealsChangeMeal;

  /// No description provided for @mealsChangeDish.
  ///
  /// In zh, this message translates to:
  /// **'换这道'**
  String get mealsChangeDish;

  /// No description provided for @mealsRoleStaple.
  ///
  /// In zh, this message translates to:
  /// **'主食'**
  String get mealsRoleStaple;

  /// No description provided for @mealsRoleMain.
  ///
  /// In zh, this message translates to:
  /// **'主菜'**
  String get mealsRoleMain;

  /// No description provided for @mealsRoleSide.
  ///
  /// In zh, this message translates to:
  /// **'配菜'**
  String get mealsRoleSide;

  /// No description provided for @mealsRoleSoup.
  ///
  /// In zh, this message translates to:
  /// **'汤'**
  String get mealsRoleSoup;

  /// No description provided for @mealsRoleDrink.
  ///
  /// In zh, this message translates to:
  /// **'饮品'**
  String get mealsRoleDrink;

  /// No description provided for @mealsPreferenceChip.
  ///
  /// In zh, this message translates to:
  /// **'偏好：'**
  String get mealsPreferenceChip;

  /// No description provided for @mealsPreferencePlaceholder.
  ///
  /// In zh, this message translates to:
  /// **'一句话偏好（如：想吃清淡的）'**
  String get mealsPreferencePlaceholder;

  /// No description provided for @mealsApplyPreference.
  ///
  /// In zh, this message translates to:
  /// **'应用'**
  String get mealsApplyPreference;

  /// No description provided for @mealsPreferenceTargetCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前餐'**
  String get mealsPreferenceTargetCurrent;

  /// No description provided for @mealsPreferenceTargetAll.
  ///
  /// In zh, this message translates to:
  /// **'三餐全部'**
  String get mealsPreferenceTargetAll;

  /// No description provided for @mealsPreferenceApplied.
  ///
  /// In zh, this message translates to:
  /// **'已按偏好重新组合'**
  String get mealsPreferenceApplied;

  /// No description provided for @mealsEstimatedToday.
  ///
  /// In zh, this message translates to:
  /// **'今日预估'**
  String get mealsEstimatedToday;

  /// No description provided for @chartsAverage.
  ///
  /// In zh, this message translates to:
  /// **'平均'**
  String get chartsAverage;

  /// No description provided for @chartsRange.
  ///
  /// In zh, this message translates to:
  /// **'范围'**
  String get chartsRange;

  /// No description provided for @plansDays.
  ///
  /// In zh, this message translates to:
  /// **'天'**
  String get plansDays;

  /// No description provided for @navPlans.
  ///
  /// In zh, this message translates to:
  /// **'试算'**
  String get navPlans;

  /// No description provided for @plansNewPlan.
  ///
  /// In zh, this message translates to:
  /// **'新建方案'**
  String get plansNewPlan;

  /// No description provided for @plansItems.
  ///
  /// In zh, this message translates to:
  /// **'食材项目'**
  String get plansItems;

  /// No description provided for @plansEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑方案'**
  String get plansEdit;

  /// No description provided for @plansKindMeal.
  ///
  /// In zh, this message translates to:
  /// **'一顿'**
  String get plansKindMeal;

  /// No description provided for @plansGroupOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get plansGroupOther;

  /// No description provided for @plansBadgeMeal.
  ///
  /// In zh, this message translates to:
  /// **'餐'**
  String get plansBadgeMeal;

  /// No description provided for @plansBadgeDay.
  ///
  /// In zh, this message translates to:
  /// **'顿'**
  String get plansBadgeDay;

  /// No description provided for @plansKindDay.
  ///
  /// In zh, this message translates to:
  /// **'一日'**
  String get plansKindDay;

  /// No description provided for @plansItemCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 项'**
  String plansItemCount(Object count);

  /// No description provided for @plansSetToday.
  ///
  /// In zh, this message translates to:
  /// **'设为今日'**
  String get plansSetToday;

  /// No description provided for @plansSetTodayDone.
  ///
  /// In zh, this message translates to:
  /// **'已设为今日推荐，回首页查看'**
  String get plansSetTodayDone;

  /// No description provided for @plansSetTodayFailed.
  ///
  /// In zh, this message translates to:
  /// **'设为今日失败'**
  String get plansSetTodayFailed;

  /// No description provided for @plansDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除方案'**
  String get plansDeleteTitle;

  /// No description provided for @plansEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有试算方案'**
  String get plansEmpty;

  /// No description provided for @plansPlanName.
  ///
  /// In zh, this message translates to:
  /// **'方案名称'**
  String get plansPlanName;

  /// No description provided for @plansAddItem.
  ///
  /// In zh, this message translates to:
  /// **'添加条目'**
  String get plansAddItem;

  /// No description provided for @plansAddRecipe.
  ///
  /// In zh, this message translates to:
  /// **'添加菜谱'**
  String get plansAddRecipe;

  /// No description provided for @plansItemAdded.
  ///
  /// In zh, this message translates to:
  /// **'已添加，可在列表调整'**
  String get plansItemAdded;

  /// No description provided for @plansServings.
  ///
  /// In zh, this message translates to:
  /// **'份量'**
  String get plansServings;

  /// No description provided for @plansServingsPlus.
  ///
  /// In zh, this message translates to:
  /// **'份量 +1'**
  String get plansServingsPlus;

  /// No description provided for @plansQuantityMinus.
  ///
  /// In zh, this message translates to:
  /// **'减少数量'**
  String get plansQuantityMinus;

  /// No description provided for @plansQuantityPlus.
  ///
  /// In zh, this message translates to:
  /// **'增加数量'**
  String get plansQuantityPlus;

  /// No description provided for @plansQuantity.
  ///
  /// In zh, this message translates to:
  /// **'数量'**
  String get plansQuantity;

  /// No description provided for @plansTotals.
  ///
  /// In zh, this message translates to:
  /// **'合计 vs 目标'**
  String get plansTotals;

  /// No description provided for @plansTotalCost.
  ///
  /// In zh, this message translates to:
  /// **'成本'**
  String get plansTotalCost;

  /// No description provided for @plansCalories.
  ///
  /// In zh, this message translates to:
  /// **'热量'**
  String get plansCalories;

  /// No description provided for @plansProtein.
  ///
  /// In zh, this message translates to:
  /// **'蛋白质'**
  String get plansProtein;

  /// No description provided for @plansFat.
  ///
  /// In zh, this message translates to:
  /// **'脂肪'**
  String get plansFat;

  /// No description provided for @plansTarget.
  ///
  /// In zh, this message translates to:
  /// **'目标'**
  String get plansTarget;

  /// No description provided for @plansCostTrend.
  ///
  /// In zh, this message translates to:
  /// **'成本走势'**
  String get plansCostTrend;

  /// No description provided for @chartsLow.
  ///
  /// In zh, this message translates to:
  /// **'最低'**
  String get chartsLow;

  /// No description provided for @chartsHigh.
  ///
  /// In zh, this message translates to:
  /// **'最高'**
  String get chartsHigh;

  /// No description provided for @plansSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存'**
  String get plansSaved;

  /// No description provided for @plansSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存失败'**
  String get plansSaveFailed;

  /// No description provided for @plansTypeRecipe.
  ///
  /// In zh, this message translates to:
  /// **'菜谱'**
  String get plansTypeRecipe;

  /// No description provided for @plansTypeIngredient.
  ///
  /// In zh, this message translates to:
  /// **'原料'**
  String get plansTypeIngredient;

  /// No description provided for @plansTypeProduct.
  ///
  /// In zh, this message translates to:
  /// **'商品'**
  String get plansTypeProduct;

  /// No description provided for @homeSwapAll.
  ///
  /// In zh, this message translates to:
  /// **'换一换'**
  String get homeSwapAll;

  /// No description provided for @homeNotSet.
  ///
  /// In zh, this message translates to:
  /// **'未设置'**
  String get homeNotSet;

  /// No description provided for @homeBreakfast.
  ///
  /// In zh, this message translates to:
  /// **'早餐'**
  String get homeBreakfast;

  /// No description provided for @homeLunch.
  ///
  /// In zh, this message translates to:
  /// **'午餐'**
  String get homeLunch;

  /// No description provided for @homeDinner.
  ///
  /// In zh, this message translates to:
  /// **'晚餐'**
  String get homeDinner;

  /// No description provided for @homeProtein.
  ///
  /// In zh, this message translates to:
  /// **'蛋白'**
  String get homeProtein;

  /// No description provided for @homeCarbs.
  ///
  /// In zh, this message translates to:
  /// **'碳水'**
  String get homeCarbs;

  /// No description provided for @homeFat.
  ///
  /// In zh, this message translates to:
  /// **'脂肪'**
  String get homeFat;

  /// No description provided for @homeSwap.
  ///
  /// In zh, this message translates to:
  /// **'换一个'**
  String get homeSwap;

  /// No description provided for @homeConnectionTimeout.
  ///
  /// In zh, this message translates to:
  /// **'网络连接超时，请检查网络后重试'**
  String get homeConnectionTimeout;

  /// No description provided for @homeConnectionFailed.
  ///
  /// In zh, this message translates to:
  /// **'网络连接失败，请检查网络后重试'**
  String get homeConnectionFailed;

  /// No description provided for @homeServerBusy.
  ///
  /// In zh, this message translates to:
  /// **'服务器繁忙，请稍后重试'**
  String get homeServerBusy;

  /// No description provided for @homeResourceNotFound.
  ///
  /// In zh, this message translates to:
  /// **'请求的资源不存在'**
  String get homeResourceNotFound;

  /// No description provided for @homeLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'加载失败，请稍后重试'**
  String get homeLoadFailed;

  /// No description provided for @homeGeneratingTimeout.
  ///
  /// In zh, this message translates to:
  /// **'推荐正在生成中，请稍后刷新查看'**
  String get homeGeneratingTimeout;

  /// No description provided for @homeSwapLimit.
  ///
  /// In zh, this message translates to:
  /// **'今天这餐换得太多次了，明天再来吧'**
  String get homeSwapLimit;

  /// No description provided for @homeSwapFailed.
  ///
  /// In zh, this message translates to:
  /// **'换菜失败，请稍后重试'**
  String get homeSwapFailed;

  /// No description provided for @homeSwapTimeout.
  ///
  /// In zh, this message translates to:
  /// **'换菜超时，请稍后重试'**
  String get homeSwapTimeout;

  /// No description provided for @homeSwapAllLimit.
  ///
  /// In zh, this message translates to:
  /// **'今天换得太多次了，明天再来吧'**
  String get homeSwapAllLimit;

  /// No description provided for @homeRefreshFailed.
  ///
  /// In zh, this message translates to:
  /// **'刷新失败，请稍后重试'**
  String get homeRefreshFailed;

  /// No description provided for @homeRefreshTimeout.
  ///
  /// In zh, this message translates to:
  /// **'刷新超时，请稍后重试'**
  String get homeRefreshTimeout;

  /// No description provided for @recipeTitle.
  ///
  /// In zh, this message translates to:
  /// **'菜谱'**
  String get recipeTitle;

  /// No description provided for @recipeDetailTitle.
  ///
  /// In zh, this message translates to:
  /// **'菜谱详情'**
  String get recipeDetailTitle;

  /// No description provided for @recipeAnalysisTitle.
  ///
  /// In zh, this message translates to:
  /// **'菜谱分析'**
  String get recipeAnalysisTitle;

  /// No description provided for @recipeAnalysisChip.
  ///
  /// In zh, this message translates to:
  /// **'分析'**
  String get recipeAnalysisChip;

  /// No description provided for @recipeSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索菜谱...'**
  String get recipeSearch;

  /// No description provided for @recipeCreateTooltip.
  ///
  /// In zh, this message translates to:
  /// **'创建菜谱'**
  String get recipeCreateTooltip;

  /// No description provided for @recipeLoading.
  ///
  /// In zh, this message translates to:
  /// **'加载菜谱...'**
  String get recipeLoading;

  /// No description provided for @recipeEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无菜谱'**
  String get recipeEmptyTitle;

  /// No description provided for @recipeEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'点击右下角创建第一个菜谱'**
  String get recipeEmptySubtitle;

  /// No description provided for @recipeCategory.
  ///
  /// In zh, this message translates to:
  /// **'分类'**
  String get recipeCategory;

  /// No description provided for @recipeDifficulty.
  ///
  /// In zh, this message translates to:
  /// **'难度'**
  String get recipeDifficulty;

  /// No description provided for @recipeUsedIngredients.
  ///
  /// In zh, this message translates to:
  /// **'所用食材'**
  String get recipeUsedIngredients;

  /// No description provided for @recipeSearchIngredientsHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索食材（可多选）'**
  String get recipeSearchIngredientsHint;

  /// No description provided for @recipeSpecialConditions.
  ///
  /// In zh, this message translates to:
  /// **'特殊条件'**
  String get recipeSpecialConditions;

  /// No description provided for @recipeConditionUnpriced.
  ///
  /// In zh, this message translates to:
  /// **'存在原料没有维护价格'**
  String get recipeConditionUnpriced;

  /// No description provided for @recipeConditionUnnourished.
  ///
  /// In zh, this message translates to:
  /// **'存在原料没有维护营养成分'**
  String get recipeConditionUnnourished;

  /// No description provided for @recipeServingsCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 人份'**
  String recipeServingsCount(Object count);

  /// No description provided for @recipeCostPerServings.
  ///
  /// In zh, this message translates to:
  /// **'{amount} / {count} 人份'**
  String recipeCostPerServings(Object amount, Object count);

  /// No description provided for @recipeCostPerServing.
  ///
  /// In zh, this message translates to:
  /// **'{amount} / 份'**
  String recipeCostPerServing(Object amount);

  /// No description provided for @recipeCaloriesPerServing.
  ///
  /// In zh, this message translates to:
  /// **'{amount} kcal/份'**
  String recipeCaloriesPerServing(Object amount);

  /// No description provided for @recipeCategoryMeatDish.
  ///
  /// In zh, this message translates to:
  /// **'荤菜'**
  String get recipeCategoryMeatDish;

  /// No description provided for @recipeCategoryVegetableDish.
  ///
  /// In zh, this message translates to:
  /// **'素菜'**
  String get recipeCategoryVegetableDish;

  /// No description provided for @recipeCategorySeafood.
  ///
  /// In zh, this message translates to:
  /// **'水产'**
  String get recipeCategorySeafood;

  /// No description provided for @recipeCategoryStaple.
  ///
  /// In zh, this message translates to:
  /// **'主食'**
  String get recipeCategoryStaple;

  /// No description provided for @recipeCategorySoupPorridge.
  ///
  /// In zh, this message translates to:
  /// **'汤与粥'**
  String get recipeCategorySoupPorridge;

  /// No description provided for @recipeCategoryBreakfast.
  ///
  /// In zh, this message translates to:
  /// **'早餐'**
  String get recipeCategoryBreakfast;

  /// No description provided for @recipeCategoryDessert.
  ///
  /// In zh, this message translates to:
  /// **'甜品'**
  String get recipeCategoryDessert;

  /// No description provided for @recipeCategorySeasoning.
  ///
  /// In zh, this message translates to:
  /// **'调料'**
  String get recipeCategorySeasoning;

  /// No description provided for @recipeCategorySemiFinished.
  ///
  /// In zh, this message translates to:
  /// **'半成品'**
  String get recipeCategorySemiFinished;

  /// No description provided for @recipeCategorySnack.
  ///
  /// In zh, this message translates to:
  /// **'小食'**
  String get recipeCategorySnack;

  /// No description provided for @recipeDifficultySimple.
  ///
  /// In zh, this message translates to:
  /// **'简单'**
  String get recipeDifficultySimple;

  /// No description provided for @recipeDifficultyEasy.
  ///
  /// In zh, this message translates to:
  /// **'容易'**
  String get recipeDifficultyEasy;

  /// No description provided for @recipeDifficultyMedium.
  ///
  /// In zh, this message translates to:
  /// **'中等'**
  String get recipeDifficultyMedium;

  /// No description provided for @recipeDifficultyHard.
  ///
  /// In zh, this message translates to:
  /// **'困难'**
  String get recipeDifficultyHard;

  /// No description provided for @recipeDifficultyExpert.
  ///
  /// In zh, this message translates to:
  /// **'专家'**
  String get recipeDifficultyExpert;

  /// No description provided for @recipePublish.
  ///
  /// In zh, this message translates to:
  /// **'发布菜谱'**
  String get recipePublish;

  /// No description provided for @recipeDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除菜谱'**
  String get recipeDelete;

  /// No description provided for @recipePublishTitle.
  ///
  /// In zh, this message translates to:
  /// **'发布菜谱'**
  String get recipePublishTitle;

  /// No description provided for @recipePublishDescription.
  ///
  /// In zh, this message translates to:
  /// **'发布后菜谱将对其他用户公开。普通用户提交后需管理员审核。'**
  String get recipePublishDescription;

  /// No description provided for @recipeConfirmPublish.
  ///
  /// In zh, this message translates to:
  /// **'提交发布'**
  String get recipeConfirmPublish;

  /// No description provided for @recipePublishPending.
  ///
  /// In zh, this message translates to:
  /// **'发布已提交，待管理员审核'**
  String get recipePublishPending;

  /// No description provided for @recipePublished.
  ///
  /// In zh, this message translates to:
  /// **'菜谱已发布'**
  String get recipePublished;

  /// No description provided for @recipeDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定要删除这个菜谱吗？'**
  String get recipeDeleteConfirm;

  /// No description provided for @recipeDeleted.
  ///
  /// In zh, this message translates to:
  /// **'菜谱已删除'**
  String get recipeDeleted;

  /// No description provided for @recipeUnpublished.
  ///
  /// In zh, this message translates to:
  /// **'未发布'**
  String get recipeUnpublished;

  /// No description provided for @recipeBasicInfoTitle.
  ///
  /// In zh, this message translates to:
  /// **'基本信息'**
  String get recipeBasicInfoTitle;

  /// No description provided for @recipeEditBasicInfo.
  ///
  /// In zh, this message translates to:
  /// **'编辑基本信息'**
  String get recipeEditBasicInfo;

  /// No description provided for @recipeCostEstimate.
  ///
  /// In zh, this message translates to:
  /// **'成本估算'**
  String get recipeCostEstimate;

  /// No description provided for @recipeNoCostData.
  ///
  /// In zh, this message translates to:
  /// **'暂无成本数据'**
  String get recipeNoCostData;

  /// No description provided for @recipeIngredients.
  ///
  /// In zh, this message translates to:
  /// **'原料'**
  String get recipeIngredients;

  /// No description provided for @recipeEditIngredients.
  ///
  /// In zh, this message translates to:
  /// **'编辑原料'**
  String get recipeEditIngredients;

  /// No description provided for @recipeNoIngredients.
  ///
  /// In zh, this message translates to:
  /// **'暂无原料'**
  String get recipeNoIngredients;

  /// No description provided for @recipeOptional.
  ///
  /// In zh, this message translates to:
  /// **'可选'**
  String get recipeOptional;

  /// No description provided for @recipeCalculatedFromIngredientsCost.
  ///
  /// In zh, this message translates to:
  /// **'根据以下食材计算成本：'**
  String get recipeCalculatedFromIngredientsCost;

  /// No description provided for @recipePriceStaleTooltip.
  ///
  /// In zh, this message translates to:
  /// **'价格更新于 {date}，已超过 30 天未更新'**
  String recipePriceStaleTooltip(Object date);

  /// No description provided for @recipeGotIt.
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get recipeGotIt;

  /// No description provided for @recipeRecommendedQuantity.
  ///
  /// In zh, this message translates to:
  /// **'推荐 {quantity} {unit}'**
  String recipeRecommendedQuantity(Object quantity, Object unit);

  /// No description provided for @recipeSteps.
  ///
  /// In zh, this message translates to:
  /// **'做法步骤'**
  String get recipeSteps;

  /// No description provided for @recipeEditSteps.
  ///
  /// In zh, this message translates to:
  /// **'编辑做法'**
  String get recipeEditSteps;

  /// No description provided for @recipeNoSteps.
  ///
  /// In zh, this message translates to:
  /// **'暂无步骤'**
  String get recipeNoSteps;

  /// No description provided for @recipeStepMinutes.
  ///
  /// In zh, this message translates to:
  /// **'{count} 分钟'**
  String recipeStepMinutes(Object count);

  /// No description provided for @recipeNutritionPerServing.
  ///
  /// In zh, this message translates to:
  /// **'营养成分（每份）'**
  String get recipeNutritionPerServing;

  /// No description provided for @recipeTips.
  ///
  /// In zh, this message translates to:
  /// **'小贴士'**
  String get recipeTips;

  /// No description provided for @recipeEditTips.
  ///
  /// In zh, this message translates to:
  /// **'编辑小贴士'**
  String get recipeEditTips;

  /// No description provided for @recipeNoTips.
  ///
  /// In zh, this message translates to:
  /// **'暂无小贴士'**
  String get recipeNoTips;

  /// No description provided for @recipePreviousImage.
  ///
  /// In zh, this message translates to:
  /// **'上一张'**
  String get recipePreviousImage;

  /// No description provided for @recipeNextImage.
  ///
  /// In zh, this message translates to:
  /// **'下一张'**
  String get recipeNextImage;

  /// No description provided for @recipeCreateTitle.
  ///
  /// In zh, this message translates to:
  /// **'创建菜谱'**
  String get recipeCreateTitle;

  /// No description provided for @recipeEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑菜谱'**
  String get recipeEditTitle;

  /// No description provided for @recipeName.
  ///
  /// In zh, this message translates to:
  /// **'菜谱名称'**
  String get recipeName;

  /// No description provided for @recipeIntroduction.
  ///
  /// In zh, this message translates to:
  /// **'简介'**
  String get recipeIntroduction;

  /// No description provided for @recipeServingsField.
  ///
  /// In zh, this message translates to:
  /// **'份数'**
  String get recipeServingsField;

  /// No description provided for @recipeTotalTimeMinutes.
  ///
  /// In zh, this message translates to:
  /// **'总时间（分钟）'**
  String get recipeTotalTimeMinutes;

  /// No description provided for @recipeResultIngredient.
  ///
  /// In zh, this message translates to:
  /// **'成品产出原料'**
  String get recipeResultIngredient;

  /// No description provided for @recipeImageManager.
  ///
  /// In zh, this message translates to:
  /// **'配图管理'**
  String get recipeImageManager;

  /// No description provided for @recipeUpload.
  ///
  /// In zh, this message translates to:
  /// **'上传'**
  String get recipeUpload;

  /// No description provided for @recipeCoverHint.
  ///
  /// In zh, this message translates to:
  /// **'第一张图片为封面。'**
  String get recipeCoverHint;

  /// No description provided for @recipeCover.
  ///
  /// In zh, this message translates to:
  /// **'封面'**
  String get recipeCover;

  /// No description provided for @recipeDeleteImage.
  ///
  /// In zh, this message translates to:
  /// **'删除图片'**
  String get recipeDeleteImage;

  /// No description provided for @recipeDragToReorder.
  ///
  /// In zh, this message translates to:
  /// **'拖动排序'**
  String get recipeDragToReorder;

  /// No description provided for @recipeUnitUnspecified.
  ///
  /// In zh, this message translates to:
  /// **'不指定'**
  String get recipeUnitUnspecified;

  /// No description provided for @recipeIngredientField.
  ///
  /// In zh, this message translates to:
  /// **'原料'**
  String get recipeIngredientField;

  /// No description provided for @recipeAddIngredient.
  ///
  /// In zh, this message translates to:
  /// **'添加原料'**
  String get recipeAddIngredient;

  /// No description provided for @recipeMoveUp.
  ///
  /// In zh, this message translates to:
  /// **'上移'**
  String get recipeMoveUp;

  /// No description provided for @recipeMoveDown.
  ///
  /// In zh, this message translates to:
  /// **'下移'**
  String get recipeMoveDown;

  /// No description provided for @recipeQuantityNumeric.
  ///
  /// In zh, this message translates to:
  /// **'数值'**
  String get recipeQuantityNumeric;

  /// No description provided for @recipeQuantityToTaste.
  ///
  /// In zh, this message translates to:
  /// **'适量'**
  String get recipeQuantityToTaste;

  /// No description provided for @recipeQuantitySmall.
  ///
  /// In zh, this message translates to:
  /// **'少许'**
  String get recipeQuantitySmall;

  /// No description provided for @recipeRecommendedAmount.
  ///
  /// In zh, this message translates to:
  /// **'推荐量'**
  String get recipeRecommendedAmount;

  /// No description provided for @recipeMinimum.
  ///
  /// In zh, this message translates to:
  /// **'最小'**
  String get recipeMinimum;

  /// No description provided for @recipeMaximum.
  ///
  /// In zh, this message translates to:
  /// **'最大'**
  String get recipeMaximum;

  /// No description provided for @recipeNote.
  ///
  /// In zh, this message translates to:
  /// **'备注'**
  String get recipeNote;

  /// No description provided for @recipeStepNumberLabel.
  ///
  /// In zh, this message translates to:
  /// **'步骤 {index}'**
  String recipeStepNumberLabel(Object index);

  /// No description provided for @recipeStepContent.
  ///
  /// In zh, this message translates to:
  /// **'内容'**
  String get recipeStepContent;

  /// No description provided for @recipeStepDuration.
  ///
  /// In zh, this message translates to:
  /// **'耗时（分钟）'**
  String get recipeStepDuration;

  /// No description provided for @recipeStepTips.
  ///
  /// In zh, this message translates to:
  /// **'步骤提示'**
  String get recipeStepTips;

  /// No description provided for @recipeAddStep.
  ///
  /// In zh, this message translates to:
  /// **'添加步骤'**
  String get recipeAddStep;

  /// No description provided for @recipeAddTip.
  ///
  /// In zh, this message translates to:
  /// **'添加小贴士'**
  String get recipeAddTip;

  /// No description provided for @recipeSaveChanges.
  ///
  /// In zh, this message translates to:
  /// **'保存修改'**
  String get recipeSaveChanges;

  /// No description provided for @recipeNoSectionChanges.
  ///
  /// In zh, this message translates to:
  /// **'当前部分没有修改'**
  String get recipeNoSectionChanges;

  /// No description provided for @recipeNameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入菜谱名称'**
  String get recipeNameRequired;

  /// No description provided for @recipeLoadFailedError.
  ///
  /// In zh, this message translates to:
  /// **'菜谱加载失败，请重试'**
  String get recipeLoadFailedError;

  /// No description provided for @recipeImagePickFailed.
  ///
  /// In zh, this message translates to:
  /// **'选择图片失败，请重试'**
  String get recipeImagePickFailed;

  /// No description provided for @recipeImageUploaded.
  ///
  /// In zh, this message translates to:
  /// **'图片已上传，保存后生效'**
  String get recipeImageUploaded;

  /// No description provided for @recipeImageUploadFailed.
  ///
  /// In zh, this message translates to:
  /// **'图片上传失败，请重试'**
  String get recipeImageUploadFailed;

  /// No description provided for @recipeIngredientQuantityIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'第 {row} 行原料的用量组合不完整：仅支持推荐值、推荐值+区间或仅区间'**
  String recipeIngredientQuantityIncomplete(Object row);

  /// No description provided for @recipeIngredientFallbackName.
  ///
  /// In zh, this message translates to:
  /// **'原料 #{id}'**
  String recipeIngredientFallbackName(Object id);

  /// No description provided for @recipeSaveSuccess.
  ///
  /// In zh, this message translates to:
  /// **'保存成功'**
  String get recipeSaveSuccess;

  /// No description provided for @recipeCostShare.
  ///
  /// In zh, this message translates to:
  /// **'食材成本占比'**
  String get recipeCostShare;

  /// No description provided for @recipeUnknownIngredient.
  ///
  /// In zh, this message translates to:
  /// **'未知食材'**
  String get recipeUnknownIngredient;

  /// No description provided for @recipeOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get recipeOther;

  /// No description provided for @recipeCostTrend.
  ///
  /// In zh, this message translates to:
  /// **'成本趋势'**
  String get recipeCostTrend;

  /// No description provided for @recipeNoCostTrend.
  ///
  /// In zh, this message translates to:
  /// **'暂无成本历史数据'**
  String get recipeNoCostTrend;

  /// No description provided for @recipeNoStackedCostTrend.
  ///
  /// In zh, this message translates to:
  /// **'暂无成本趋势数据'**
  String get recipeNoStackedCostTrend;

  /// No description provided for @recipeWeek.
  ///
  /// In zh, this message translates to:
  /// **'周'**
  String get recipeWeek;

  /// No description provided for @recipeMonth.
  ///
  /// In zh, this message translates to:
  /// **'月'**
  String get recipeMonth;

  /// No description provided for @recipeQuarter.
  ///
  /// In zh, this message translates to:
  /// **'季'**
  String get recipeQuarter;

  /// No description provided for @recipeYear.
  ///
  /// In zh, this message translates to:
  /// **'年'**
  String get recipeYear;

  /// No description provided for @recipeAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get recipeAll;

  /// No description provided for @recipeAverageLabel.
  ///
  /// In zh, this message translates to:
  /// **'均价'**
  String get recipeAverageLabel;

  /// No description provided for @recipeRangeLabel.
  ///
  /// In zh, this message translates to:
  /// **'区间'**
  String get recipeRangeLabel;

  /// No description provided for @recipeTotalLabel.
  ///
  /// In zh, this message translates to:
  /// **'合计'**
  String get recipeTotalLabel;

  /// No description provided for @recipeMerchantCostEstimate.
  ///
  /// In zh, this message translates to:
  /// **'按商家预估成本'**
  String get recipeMerchantCostEstimate;

  /// No description provided for @recipeNoMerchantPriceData.
  ///
  /// In zh, this message translates to:
  /// **'暂无商家价格数据'**
  String get recipeNoMerchantPriceData;

  /// No description provided for @recipeBestValue.
  ///
  /// In zh, this message translates to:
  /// **'最实惠 ✓'**
  String get recipeBestValue;

  /// No description provided for @recipeCoveredCount.
  ///
  /// In zh, this message translates to:
  /// **'覆盖 {covered}/{total} 种食材'**
  String recipeCoveredCount(Object covered, Object total);

  /// No description provided for @recipeInStore.
  ///
  /// In zh, this message translates to:
  /// **'本店 {amount}'**
  String recipeInStore(Object amount);

  /// No description provided for @recipeExternal.
  ///
  /// In zh, this message translates to:
  /// **'外部 {amount}'**
  String recipeExternal(Object amount);

  /// No description provided for @recipeMissingIngredients.
  ///
  /// In zh, this message translates to:
  /// **'⚠ 需外购 {ingredients}'**
  String recipeMissingIngredients(Object ingredients);

  /// No description provided for @recipeMerchantFallbackName.
  ///
  /// In zh, this message translates to:
  /// **'商家 #{id}'**
  String recipeMerchantFallbackName(Object id);

  /// No description provided for @recipeMerchantPriceRecommendation.
  ///
  /// In zh, this message translates to:
  /// **'商家比价推荐'**
  String get recipeMerchantPriceRecommendation;

  /// No description provided for @recipeNoMerchantComparisonData.
  ///
  /// In zh, this message translates to:
  /// **'暂无比价数据'**
  String get recipeNoMerchantComparisonData;

  /// No description provided for @recipeIngredientAndAmount.
  ///
  /// In zh, this message translates to:
  /// **'食材 / 用量'**
  String get recipeIngredientAndAmount;

  /// No description provided for @recipeNutritionSources.
  ///
  /// In zh, this message translates to:
  /// **'营养贡献溯源'**
  String get recipeNutritionSources;

  /// No description provided for @recipeNrvMetrics.
  ///
  /// In zh, this message translates to:
  /// **'NRV 指标'**
  String get recipeNrvMetrics;

  /// No description provided for @recipeAllNutrients.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get recipeAllNutrients;

  /// No description provided for @recipeDisplayRange.
  ///
  /// In zh, this message translates to:
  /// **'显示范围'**
  String get recipeDisplayRange;

  /// No description provided for @recipeSource.
  ///
  /// In zh, this message translates to:
  /// **'来源'**
  String get recipeSource;

  /// No description provided for @recipeTags.
  ///
  /// In zh, this message translates to:
  /// **'标签'**
  String get recipeTags;

  /// No description provided for @recipeTotalTime.
  ///
  /// In zh, this message translates to:
  /// **'总时间'**
  String get recipeTotalTime;

  /// No description provided for @recipeImages.
  ///
  /// In zh, this message translates to:
  /// **'配图'**
  String get recipeImages;

  /// No description provided for @recipeCalculatedFromIngredientsPrice.
  ///
  /// In zh, this message translates to:
  /// **'根据以下食材计算价格：'**
  String get recipeCalculatedFromIngredientsPrice;

  /// No description provided for @nutritionNutrientCopper.
  ///
  /// In zh, this message translates to:
  /// **'铜'**
  String get nutritionNutrientCopper;

  /// No description provided for @nutritionNutrientManganese.
  ///
  /// In zh, this message translates to:
  /// **'锰'**
  String get nutritionNutrientManganese;

  /// No description provided for @nutritionNutrientSelenium.
  ///
  /// In zh, this message translates to:
  /// **'硒'**
  String get nutritionNutrientSelenium;

  /// No description provided for @barcodeScannerTitle.
  ///
  /// In zh, this message translates to:
  /// **'扫描条码'**
  String get barcodeScannerTitle;

  /// No description provided for @entityUnitsMaintain.
  ///
  /// In zh, this message translates to:
  /// **'维护'**
  String get entityUnitsMaintain;

  /// No description provided for @entityUnitsNoCustomUnits.
  ///
  /// In zh, this message translates to:
  /// **'暂无自定义单位'**
  String get entityUnitsNoCustomUnits;

  /// No description provided for @entityUnitsUnmappedTitle.
  ///
  /// In zh, this message translates to:
  /// **'待配置单位（来自菜谱，默认 100 g）'**
  String get entityUnitsUnmappedTitle;

  /// No description provided for @entityUnitsSourceAuto.
  ///
  /// In zh, this message translates to:
  /// **'自动'**
  String get entityUnitsSourceAuto;

  /// No description provided for @entityUnitsSourceManual.
  ///
  /// In zh, this message translates to:
  /// **'手动'**
  String get entityUnitsSourceManual;

  /// No description provided for @entityUnitsDensityInfo.
  ///
  /// In zh, this message translates to:
  /// **'密度信息'**
  String get entityUnitsDensityInfo;

  /// No description provided for @entityUnitsNoDensityData.
  ///
  /// In zh, this message translates to:
  /// **'暂无密度数据'**
  String get entityUnitsNoDensityData;

  /// No description provided for @placeKindHome.
  ///
  /// In zh, this message translates to:
  /// **'家'**
  String get placeKindHome;

  /// No description provided for @placeKindWork.
  ///
  /// In zh, this message translates to:
  /// **'公司'**
  String get placeKindWork;

  /// No description provided for @placeKindOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get placeKindOther;

  /// No description provided for @placeAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加地点'**
  String get placeAdd;

  /// No description provided for @placeDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除地点'**
  String get placeDeleteTitle;

  /// No description provided for @placeDeleteMessage.
  ///
  /// In zh, this message translates to:
  /// **'确定删除「{name}」吗？'**
  String placeDeleteMessage(Object name);

  /// No description provided for @placeAdded.
  ///
  /// In zh, this message translates to:
  /// **'已添加地点'**
  String get placeAdded;

  /// No description provided for @placeSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存'**
  String get placeSaved;

  /// No description provided for @placeEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无地点'**
  String get placeEmptyTitle;

  /// No description provided for @placeEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'点右下角 + 添加（家、公司等）'**
  String get placeEmptySubtitle;

  /// No description provided for @placeMoreActions.
  ///
  /// In zh, this message translates to:
  /// **'更多操作'**
  String get placeMoreActions;

  /// No description provided for @placeSetDefault.
  ///
  /// In zh, this message translates to:
  /// **'设为默认'**
  String get placeSetDefault;

  /// No description provided for @placeSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'{kind} · 视野 {radius} km · {coordinates}'**
  String placeSubtitle(Object kind, String radius, Object coordinates);

  /// No description provided for @placeMapFeatureDisabled.
  ///
  /// In zh, this message translates to:
  /// **'地图功能已关闭，无法维护常用地点'**
  String get placeMapFeatureDisabled;

  /// No description provided for @placeOperationFailedRetry.
  ///
  /// In zh, this message translates to:
  /// **'操作失败，请重试'**
  String get placeOperationFailedRetry;

  /// No description provided for @placeSelectOnMapRequired.
  ///
  /// In zh, this message translates to:
  /// **'请在地图上选择位置'**
  String get placeSelectOnMapRequired;

  /// No description provided for @placeNameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请填写名称'**
  String get placeNameRequired;

  /// No description provided for @userPlaceEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑地点'**
  String get userPlaceEditTitle;

  /// No description provided for @userPlaceNameLabel.
  ///
  /// In zh, this message translates to:
  /// **'名称（如：家、公司）'**
  String get userPlaceNameLabel;

  /// No description provided for @userPlaceTypeLabel.
  ///
  /// In zh, this message translates to:
  /// **'类型'**
  String get userPlaceTypeLabel;

  /// No description provided for @userPlaceRadiusLabel.
  ///
  /// In zh, this message translates to:
  /// **'地图视野范围（聚焦时缩放）'**
  String get userPlaceRadiusLabel;

  /// No description provided for @userPlaceAddressLabel.
  ///
  /// In zh, this message translates to:
  /// **'地址（可选）'**
  String get userPlaceAddressLabel;

  /// No description provided for @userPlacePositionLabel.
  ///
  /// In zh, this message translates to:
  /// **'位置（点击地图选择）'**
  String get userPlacePositionLabel;

  /// No description provided for @nutritionGoalsDescription.
  ///
  /// In zh, this message translates to:
  /// **'设置每日营养目标，用于饮食推荐。'**
  String get nutritionGoalsDescription;

  /// No description provided for @nutritionGoalEnergyLabel.
  ///
  /// In zh, this message translates to:
  /// **'每日热量（{unit}）'**
  String nutritionGoalEnergyLabel(Object unit);

  /// No description provided for @nutritionGoalProteinLabel.
  ///
  /// In zh, this message translates to:
  /// **'蛋白质（g）'**
  String get nutritionGoalProteinLabel;

  /// No description provided for @nutritionGoalCarbLabel.
  ///
  /// In zh, this message translates to:
  /// **'碳水（g）'**
  String get nutritionGoalCarbLabel;

  /// No description provided for @nutritionGoalFatLabel.
  ///
  /// In zh, this message translates to:
  /// **'脂肪（g）'**
  String get nutritionGoalFatLabel;

  /// No description provided for @nutritionGoalCalorieRange.
  ///
  /// In zh, this message translates to:
  /// **'每日热量需在 500-5000 千卡范围内'**
  String get nutritionGoalCalorieRange;

  /// No description provided for @nutritionGoalProteinRange.
  ///
  /// In zh, this message translates to:
  /// **'蛋白质需在 10-300 克范围内'**
  String get nutritionGoalProteinRange;

  /// No description provided for @nutritionGoalCarbRange.
  ///
  /// In zh, this message translates to:
  /// **'碳水需在 50-600 克范围内'**
  String get nutritionGoalCarbRange;

  /// No description provided for @nutritionGoalFatRange.
  ///
  /// In zh, this message translates to:
  /// **'脂肪需在 10-200 克范围内'**
  String get nutritionGoalFatRange;

  /// No description provided for @unitPreferencesDescription.
  ///
  /// In zh, this message translates to:
  /// **'设置你的默认单位，所有页面将按此显示与填写。'**
  String get unitPreferencesDescription;

  /// No description provided for @unitPreferencesEnergyUnit.
  ///
  /// In zh, this message translates to:
  /// **'能量单位'**
  String get unitPreferencesEnergyUnit;

  /// No description provided for @unitPreferencesMassUnit.
  ///
  /// In zh, this message translates to:
  /// **'默认质量单位'**
  String get unitPreferencesMassUnit;

  /// No description provided for @unitPreferencesVolumeUnit.
  ///
  /// In zh, this message translates to:
  /// **'默认容积单位'**
  String get unitPreferencesVolumeUnit;

  /// No description provided for @unitPreferencesPriceUnit.
  ///
  /// In zh, this message translates to:
  /// **'默认记价单位（含个/包/瓶）'**
  String get unitPreferencesPriceUnit;

  /// No description provided for @unitPreferencesKilocalories.
  ///
  /// In zh, this message translates to:
  /// **'千卡（kcal）'**
  String get unitPreferencesKilocalories;

  /// No description provided for @unitPreferencesKilojoules.
  ///
  /// In zh, this message translates to:
  /// **'千焦（kJ）'**
  String get unitPreferencesKilojoules;

  /// No description provided for @unitPreferencesMassHint.
  ///
  /// In zh, this message translates to:
  /// **'克（g）'**
  String get unitPreferencesMassHint;

  /// No description provided for @unitPreferencesVolumeHint.
  ///
  /// In zh, this message translates to:
  /// **'毫升（ml）'**
  String get unitPreferencesVolumeHint;

  /// No description provided for @unitPreferencesPriceHint.
  ///
  /// In zh, this message translates to:
  /// **'个'**
  String get unitPreferencesPriceHint;

  /// No description provided for @unitPreferencesNone.
  ///
  /// In zh, this message translates to:
  /// **'不设置'**
  String get unitPreferencesNone;

  /// No description provided for @unitPreferencesAbbreviation.
  ///
  /// In zh, this message translates to:
  /// **'（{abbreviation}）'**
  String unitPreferencesAbbreviation(Object abbreviation);

  /// No description provided for @unitPreferencesLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'单位列表加载失败，请重试'**
  String get unitPreferencesLoadFailed;

  /// No description provided for @proposalStatusApproved.
  ///
  /// In zh, this message translates to:
  /// **'已生效'**
  String get proposalStatusApproved;

  /// No description provided for @proposalStatusRejected.
  ///
  /// In zh, this message translates to:
  /// **'已驳回'**
  String get proposalStatusRejected;

  /// No description provided for @proposalStatusPending.
  ///
  /// In zh, this message translates to:
  /// **'待审'**
  String get proposalStatusPending;

  /// No description provided for @proposalTypeIngredient.
  ///
  /// In zh, this message translates to:
  /// **'食材'**
  String get proposalTypeIngredient;

  /// No description provided for @proposalTypeNutrition.
  ///
  /// In zh, this message translates to:
  /// **'营养'**
  String get proposalTypeNutrition;

  /// No description provided for @proposalTypeUnit.
  ///
  /// In zh, this message translates to:
  /// **'单位'**
  String get proposalTypeUnit;

  /// No description provided for @proposalTypeMerchant.
  ///
  /// In zh, this message translates to:
  /// **'商家'**
  String get proposalTypeMerchant;

  /// No description provided for @proposalTypeMerchantMerge.
  ///
  /// In zh, this message translates to:
  /// **'商家合并'**
  String get proposalTypeMerchantMerge;

  /// No description provided for @proposalTypeProduct.
  ///
  /// In zh, this message translates to:
  /// **'商品'**
  String get proposalTypeProduct;

  /// No description provided for @proposalTypeRecipe.
  ///
  /// In zh, this message translates to:
  /// **'菜谱'**
  String get proposalTypeRecipe;

  /// No description provided for @proposalTypeUsdaMatch.
  ///
  /// In zh, this message translates to:
  /// **'USDA 匹配'**
  String get proposalTypeUsdaMatch;

  /// No description provided for @proposalTypeUnknown.
  ///
  /// In zh, this message translates to:
  /// **'未知'**
  String get proposalTypeUnknown;

  /// No description provided for @proposalActionCreate.
  ///
  /// In zh, this message translates to:
  /// **'新增'**
  String get proposalActionCreate;

  /// No description provided for @proposalActionUpdate.
  ///
  /// In zh, this message translates to:
  /// **'修改'**
  String get proposalActionUpdate;

  /// No description provided for @proposalActionMerge.
  ///
  /// In zh, this message translates to:
  /// **'合并'**
  String get proposalActionMerge;

  /// No description provided for @proposalActionPublish.
  ///
  /// In zh, this message translates to:
  /// **'发布'**
  String get proposalActionPublish;

  /// No description provided for @proposalActionUnknown.
  ///
  /// In zh, this message translates to:
  /// **'未知'**
  String get proposalActionUnknown;

  /// No description provided for @proposalDetailTitle.
  ///
  /// In zh, this message translates to:
  /// **'提议 #{id}'**
  String proposalDetailTitle(int id);

  /// No description provided for @proposalEntityId.
  ///
  /// In zh, this message translates to:
  /// **'实体 ID: {id}'**
  String proposalEntityId(Object id);

  /// No description provided for @proposalReviewComment.
  ///
  /// In zh, this message translates to:
  /// **'审核意见'**
  String get proposalReviewComment;

  /// No description provided for @proposalChanges.
  ///
  /// In zh, this message translates to:
  /// **'变更内容'**
  String get proposalChanges;

  /// No description provided for @proposalNoDetails.
  ///
  /// In zh, this message translates to:
  /// **'无明细'**
  String get proposalNoDetails;

  /// No description provided for @proposalValueNone.
  ///
  /// In zh, this message translates to:
  /// **'无'**
  String get proposalValueNone;

  /// No description provided for @proposalEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无提议'**
  String get proposalEmptyTitle;

  /// No description provided for @proposalEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'对共享数据的修改会显示在这里'**
  String get proposalEmptySubtitle;

  /// No description provided for @commonConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认'**
  String get commonConfirm;

  /// No description provided for @commonLoadFailedRetry.
  ///
  /// In zh, this message translates to:
  /// **'加载失败，请重试'**
  String get commonLoadFailedRetry;

  /// No description provided for @productMergeIntoProduct.
  ///
  /// In zh, this message translates to:
  /// **'合并到关联商品'**
  String get productMergeIntoProduct;

  /// No description provided for @productMergeDialogPrompt.
  ///
  /// In zh, this message translates to:
  /// **'选择要把 {name} 合并到哪个商品：'**
  String productMergeDialogPrompt(Object name);

  /// No description provided for @productMergeNoSiblings.
  ///
  /// In zh, this message translates to:
  /// **'当前原料下没有其他商品可以合并'**
  String get productMergeNoSiblings;

  /// No description provided for @productMergeSuccess.
  ///
  /// In zh, this message translates to:
  /// **'合并成功'**
  String get productMergeSuccess;

  /// No description provided for @productMergeFailed.
  ///
  /// In zh, this message translates to:
  /// **'合并失败'**
  String get productMergeFailed;

  /// No description provided for @productMergeProposalSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'合并提议已提交，待管理员审核'**
  String get productMergeProposalSubmitted;

  /// No description provided for @productSplitToIngredient.
  ///
  /// In zh, this message translates to:
  /// **'拆分为原料'**
  String get productSplitToIngredient;

  /// No description provided for @productSplitSuccess.
  ///
  /// In zh, this message translates to:
  /// **'拆分成功'**
  String get productSplitSuccess;

  /// No description provided for @productSplitFailed.
  ///
  /// In zh, this message translates to:
  /// **'拆分失败'**
  String get productSplitFailed;

  /// No description provided for @productSplitProposalSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'拆分提议已提交，待管理员审核'**
  String get productSplitProposalSubmitted;

  /// No description provided for @productSpecifyNewIngredientName.
  ///
  /// In zh, this message translates to:
  /// **'指定新原料名称'**
  String get productSpecifyNewIngredientName;

  /// No description provided for @productNewIngredientName.
  ///
  /// In zh, this message translates to:
  /// **'新原料名称'**
  String get productNewIngredientName;

  /// No description provided for @productInputIngredientName.
  ///
  /// In zh, this message translates to:
  /// **'请输入原料名称'**
  String get productInputIngredientName;

  /// No description provided for @localNewNameSuffix.
  ///
  /// In zh, this message translates to:
  /// **'(新)'**
  String get localNewNameSuffix;

  /// No description provided for @productMyWeightOverride.
  ///
  /// In zh, this message translates to:
  /// **'覆盖全局权重（仅影响我）'**
  String get productMyWeightOverride;

  /// No description provided for @productMyWeightGlobalDefault.
  ///
  /// In zh, this message translates to:
  /// **'全局默认：{value}（不覆盖即用此值）'**
  String productMyWeightGlobalDefault(Object value);

  /// No description provided for @ingredientMergeIntoOther.
  ///
  /// In zh, this message translates to:
  /// **'合并到其他原料'**
  String get ingredientMergeIntoOther;

  /// No description provided for @ingredientMergeTitle.
  ///
  /// In zh, this message translates to:
  /// **'合并原料'**
  String get ingredientMergeTitle;

  /// No description provided for @ingredientMergeDescription.
  ///
  /// In zh, this message translates to:
  /// **'合并后，当前原料的菜谱引用、商品关联将迁移到目标原料，此操作不可恢复！'**
  String get ingredientMergeDescription;

  /// No description provided for @ingredientMergeSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索目标原料'**
  String get ingredientMergeSearchHint;

  /// No description provided for @ingredientConfirmMerge.
  ///
  /// In zh, this message translates to:
  /// **'确认合并'**
  String get ingredientConfirmMerge;

  /// No description provided for @ingredientMergeConfirmText.
  ///
  /// In zh, this message translates to:
  /// **'确定要将「{source}」合并到「{target}」吗？'**
  String ingredientMergeConfirmText(Object source, Object target);

  /// No description provided for @ingredientMergeSuccess.
  ///
  /// In zh, this message translates to:
  /// **'合并成功'**
  String get ingredientMergeSuccess;

  /// No description provided for @ingredientMergeFailed.
  ///
  /// In zh, this message translates to:
  /// **'合并失败'**
  String get ingredientMergeFailed;

  /// No description provided for @ingredientMergeProposalSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'合并提议已提交，待管理员审核'**
  String get ingredientMergeProposalSubmitted;

  /// No description provided for @ingredientDeleteIngredient.
  ///
  /// In zh, this message translates to:
  /// **'删除原料'**
  String get ingredientDeleteIngredient;

  /// No description provided for @ingredientConfirmDelete.
  ///
  /// In zh, this message translates to:
  /// **'确认删除'**
  String get ingredientConfirmDelete;

  /// No description provided for @ingredientDeleteConfirmText.
  ///
  /// In zh, this message translates to:
  /// **'确定要删除原料「{name}」吗？此操作不可恢复。'**
  String ingredientDeleteConfirmText(Object name);

  /// No description provided for @ingredientDeleted.
  ///
  /// In zh, this message translates to:
  /// **'删除成功'**
  String get ingredientDeleted;

  /// No description provided for @ingredientDeleteFailed.
  ///
  /// In zh, this message translates to:
  /// **'删除失败'**
  String get ingredientDeleteFailed;

  /// No description provided for @ingredientDeleteProposalSubmitted.
  ///
  /// In zh, this message translates to:
  /// **'删除提议已提交，待管理员审核'**
  String get ingredientDeleteProposalSubmitted;

  /// No description provided for @blacklistTitle.
  ///
  /// In zh, this message translates to:
  /// **'原料黑名单'**
  String get blacklistTitle;

  /// No description provided for @blacklistQuickSelect.
  ///
  /// In zh, this message translates to:
  /// **'快速选择'**
  String get blacklistQuickSelect;

  /// No description provided for @blacklistSubscribedGroups.
  ///
  /// In zh, this message translates to:
  /// **'已订阅的分组'**
  String get blacklistSubscribedGroups;

  /// No description provided for @blacklistGroupTitle.
  ///
  /// In zh, this message translates to:
  /// **'{name}（{count} 种原料）'**
  String blacklistGroupTitle(Object name, Object count);

  /// No description provided for @blacklistManualAdd.
  ///
  /// In zh, this message translates to:
  /// **'手动添加'**
  String get blacklistManualAdd;

  /// No description provided for @blacklistManualEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无手动添加的原料'**
  String get blacklistManualEmpty;

  /// No description provided for @blacklistSearchLabel.
  ///
  /// In zh, this message translates to:
  /// **'搜索原料添加到黑名单'**
  String get blacklistSearchLabel;

  /// No description provided for @blacklistSubscribed.
  ///
  /// In zh, this message translates to:
  /// **'已订阅分组'**
  String get blacklistSubscribed;

  /// No description provided for @blacklistUnsubscribed.
  ///
  /// In zh, this message translates to:
  /// **'已取消订阅'**
  String get blacklistUnsubscribed;

  /// No description provided for @blacklistAddFailed.
  ///
  /// In zh, this message translates to:
  /// **'添加失败：{message}'**
  String blacklistAddFailed(Object message);

  /// No description provided for @blacklistRemoveFailed.
  ///
  /// In zh, this message translates to:
  /// **'移除失败：{message}'**
  String blacklistRemoveFailed(Object message);

  /// No description provided for @blacklistActionFailed.
  ///
  /// In zh, this message translates to:
  /// **'操作失败：{message}'**
  String blacklistActionFailed(Object message);

  /// No description provided for @hierarchyFactorSection.
  ///
  /// In zh, this message translates to:
  /// **'换算系数'**
  String get hierarchyFactorSection;

  /// No description provided for @hierarchyFactorDefaultHint.
  ///
  /// In zh, this message translates to:
  /// **'留空 = 1:1'**
  String get hierarchyFactorDefaultHint;

  /// No description provided for @hierarchyFactorParentQuantity.
  ///
  /// In zh, this message translates to:
  /// **'父数量'**
  String get hierarchyFactorParentQuantity;

  /// No description provided for @hierarchyFactorParentUnit.
  ///
  /// In zh, this message translates to:
  /// **'父单位'**
  String get hierarchyFactorParentUnit;

  /// No description provided for @hierarchyFactorChildQuantity.
  ///
  /// In zh, this message translates to:
  /// **'子数量'**
  String get hierarchyFactorChildQuantity;

  /// No description provided for @hierarchyFactorChildUnit.
  ///
  /// In zh, this message translates to:
  /// **'子单位'**
  String get hierarchyFactorChildUnit;

  /// No description provided for @hierarchyFactorPreview.
  ///
  /// In zh, this message translates to:
  /// **'等式预览'**
  String get hierarchyFactorPreview;

  /// No description provided for @hierarchyFactorIncomplete.
  ///
  /// In zh, this message translates to:
  /// **'换算系数需全部填写或全部留空'**
  String get hierarchyFactorIncomplete;

  /// No description provided for @ingredientActiveFallbackSummary.
  ///
  /// In zh, this message translates to:
  /// **'无直接价或直接价超期，正用替代/回退折算：{chain}'**
  String ingredientActiveFallbackSummary(Object chain);

  /// No description provided for @entityLinksIngredientHint.
  ///
  /// In zh, this message translates to:
  /// **'原料之间的换算建议改用替代/回退关系 + 换算系数（层级关系页维护）；此处关联适合商品包装链'**
  String get entityLinksIngredientHint;

  /// No description provided for @compareTitle.
  ///
  /// In zh, this message translates to:
  /// **'物价对比'**
  String get compareTitle;

  /// No description provided for @compareTabOverview.
  ///
  /// In zh, this message translates to:
  /// **'概览'**
  String get compareTabOverview;

  /// No description provided for @compareTabPrices.
  ///
  /// In zh, this message translates to:
  /// **'原料·商品'**
  String get compareTabPrices;

  /// No description provided for @compareRegions.
  ///
  /// In zh, this message translates to:
  /// **'对比地区'**
  String get compareRegions;

  /// No description provided for @compareNeedTwoRegions.
  ///
  /// In zh, this message translates to:
  /// **'选择至少两个地区开始对比'**
  String get compareNeedTwoRegions;

  /// No description provided for @compareLowestIndex.
  ///
  /// In zh, this message translates to:
  /// **'指数最低'**
  String get compareLowestIndex;

  /// No description provided for @compareRecordCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 条价格记录'**
  String compareRecordCount(Object count);

  /// No description provided for @compareEntityCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 种商品'**
  String compareEntityCount(Object count);

  /// No description provided for @comparePriceIndexTitle.
  ///
  /// In zh, this message translates to:
  /// **'物价指数（{base} = 100）'**
  String comparePriceIndexTitle(Object base);

  /// No description provided for @comparePriceIndexCaption.
  ///
  /// In zh, this message translates to:
  /// **'物价指数'**
  String get comparePriceIndexCaption;

  /// No description provided for @compareBasketNote.
  ///
  /// In zh, this message translates to:
  /// **'篮子含 {count} 种商品（基准地区近一年有记录；趋势取对比项共同有记录的商品）'**
  String compareBasketNote(Object count);

  /// No description provided for @compareBasketTrendTitle.
  ///
  /// In zh, this message translates to:
  /// **'篮子均价趋势'**
  String get compareBasketTrendTitle;

  /// No description provided for @compareTrendUnit.
  ///
  /// In zh, this message translates to:
  /// **'元/斤'**
  String get compareTrendUnit;

  /// No description provided for @compareTrendUnitJin.
  ///
  /// In zh, this message translates to:
  /// **'斤'**
  String get compareTrendUnitJin;

  /// No description provided for @compareByRegion.
  ///
  /// In zh, this message translates to:
  /// **'按地区'**
  String get compareByRegion;

  /// No description provided for @compareRegionsSuffix.
  ///
  /// In zh, this message translates to:
  /// **'等 {count} 个地区'**
  String compareRegionsSuffix(Object count);

  /// No description provided for @compareEntityTypeIngredient.
  ///
  /// In zh, this message translates to:
  /// **'原料'**
  String get compareEntityTypeIngredient;

  /// No description provided for @compareEntityTypeProduct.
  ///
  /// In zh, this message translates to:
  /// **'商品'**
  String get compareEntityTypeProduct;

  /// No description provided for @compareSelectEntities.
  ///
  /// In zh, this message translates to:
  /// **'添加实体'**
  String get compareSelectEntities;

  /// No description provided for @compareSearchEntityHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索名称'**
  String get compareSearchEntityHint;

  /// No description provided for @compareNoEntity.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配项'**
  String get compareNoEntity;

  /// No description provided for @compareMatrixTitle.
  ///
  /// In zh, this message translates to:
  /// **'各地区价格对比'**
  String get compareMatrixTitle;

  /// No description provided for @compareMatrixEntityCol.
  ///
  /// In zh, this message translates to:
  /// **'实体'**
  String get compareMatrixEntityCol;

  /// No description provided for @compareNoMatrixData.
  ///
  /// In zh, this message translates to:
  /// **'选择地区与实体后展示比价'**
  String get compareNoMatrixData;

  /// No description provided for @compareUnassignedNote.
  ///
  /// In zh, this message translates to:
  /// **'未分配地区的商家计入所有地区'**
  String get compareUnassignedNote;

  /// No description provided for @compareStaleRecord.
  ///
  /// In zh, this message translates to:
  /// **'最近记录 {days} 天前'**
  String compareStaleRecord(Object days);

  /// No description provided for @compareNoRegionData.
  ///
  /// In zh, this message translates to:
  /// **'所选地区暂无该实体价格'**
  String get compareNoRegionData;

  /// No description provided for @compareUnknownRegion.
  ///
  /// In zh, this message translates to:
  /// **'未知地区'**
  String get compareUnknownRegion;

  /// No description provided for @compareRegionPrices.
  ///
  /// In zh, this message translates to:
  /// **'各地区价格'**
  String get compareRegionPrices;

  /// No description provided for @compareSelectedCount.
  ///
  /// In zh, this message translates to:
  /// **'已选'**
  String get compareSelectedCount;

  /// No description provided for @navCompare.
  ///
  /// In zh, this message translates to:
  /// **'物价对比'**
  String get navCompare;

  /// No description provided for @compareNoBasketData.
  ///
  /// In zh, this message translates to:
  /// **'暂无篮子价格数据'**
  String get compareNoBasketData;

  /// No description provided for @compareTabRecipes.
  ///
  /// In zh, this message translates to:
  /// **'菜谱·试算'**
  String get compareTabRecipes;

  /// No description provided for @compareRecipesSection.
  ///
  /// In zh, this message translates to:
  /// **'菜谱成本'**
  String get compareRecipesSection;

  /// No description provided for @compareSelectRecipes.
  ///
  /// In zh, this message translates to:
  /// **'添加菜谱'**
  String get compareSelectRecipes;

  /// No description provided for @comparePlansSection.
  ///
  /// In zh, this message translates to:
  /// **'试算合计'**
  String get comparePlansSection;

  /// No description provided for @compareSelectPlans.
  ///
  /// In zh, this message translates to:
  /// **'添加方案'**
  String get compareSelectPlans;

  /// No description provided for @compareDimensionCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前'**
  String get compareDimensionCurrent;

  /// No description provided for @compareTotalsByRegion.
  ///
  /// In zh, this message translates to:
  /// **'各地区合计'**
  String get compareTotalsByRegion;

  /// No description provided for @compareRegionCol.
  ///
  /// In zh, this message translates to:
  /// **'地区'**
  String get compareRegionCol;

  /// No description provided for @compareMetricCost.
  ///
  /// In zh, this message translates to:
  /// **'成本'**
  String get compareMetricCost;

  /// No description provided for @compareMetricCalories.
  ///
  /// In zh, this message translates to:
  /// **'热量 (kcal)'**
  String get compareMetricCalories;

  /// No description provided for @compareMetricProtein.
  ///
  /// In zh, this message translates to:
  /// **'蛋白质 (g)'**
  String get compareMetricProtein;

  /// No description provided for @compareMetricFat.
  ///
  /// In zh, this message translates to:
  /// **'脂肪 (g)'**
  String get compareMetricFat;

  /// No description provided for @compareTabHeatmap.
  ///
  /// In zh, this message translates to:
  /// **'热力图'**
  String get compareTabHeatmap;

  /// No description provided for @compareHeatmapModeItem.
  ///
  /// In zh, this message translates to:
  /// **'单品物价'**
  String get compareHeatmapModeItem;

  /// No description provided for @compareHeatmapModeOverall.
  ///
  /// In zh, this message translates to:
  /// **'整体物价'**
  String get compareHeatmapModeOverall;

  /// No description provided for @compareHeatmapPickEntity.
  ///
  /// In zh, this message translates to:
  /// **'选择原料或商品'**
  String get compareHeatmapPickEntity;

  /// No description provided for @compareHeatmapOverallNote.
  ///
  /// In zh, this message translates to:
  /// **'按共同商品篮子显示每个商家的物价指数（全图商家中位数=100；与概览物价指数口径不同，不可直接对比）'**
  String get compareHeatmapOverallNote;

  /// No description provided for @compareHeatmapEmpty.
  ///
  /// In zh, this message translates to:
  /// **'所选地区暂无有坐标的商家价格数据'**
  String get compareHeatmapEmpty;

  /// No description provided for @compareStaleHint.
  ///
  /// In zh, this message translates to:
  /// **'价格已超期'**
  String get compareStaleHint;

  /// No description provided for @compareSampleCountUnit.
  ///
  /// In zh, this message translates to:
  /// **'种商品'**
  String get compareSampleCountUnit;

  /// No description provided for @compareAddScopeItem.
  ///
  /// In zh, this message translates to:
  /// **'加入自定义范围'**
  String get compareAddScopeItem;

  /// No description provided for @legalPrivacyPolicy.
  ///
  /// In zh, this message translates to:
  /// **'隐私政策'**
  String get legalPrivacyPolicy;

  /// No description provided for @legalTermsOfService.
  ///
  /// In zh, this message translates to:
  /// **'用户协议'**
  String get legalTermsOfService;

  /// No description provided for @legalAgreePrefix.
  ///
  /// In zh, this message translates to:
  /// **'我已阅读并同意'**
  String get legalAgreePrefix;

  /// No description provided for @legalAgreeAnd.
  ///
  /// In zh, this message translates to:
  /// **'和'**
  String get legalAgreeAnd;

  /// No description provided for @legalAgreeRequired.
  ///
  /// In zh, this message translates to:
  /// **'请先阅读并同意《隐私政策》和《用户协议》'**
  String get legalAgreeRequired;

  /// No description provided for @legalDocLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'文档加载失败，请重试'**
  String get legalDocLoadFailed;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In zh, this message translates to:
  /// **'注销账号'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountWarning.
  ///
  /// In zh, this message translates to:
  /// **'注销后，服务器上的账号及价格记录、商家、菜谱、方案、收藏、AI 设置与图片将被删除，且无法恢复（被其他用户引用的公共内容会匿名保留）。请输入密码确认。'**
  String get deleteAccountWarning;

  /// No description provided for @deleteAccountPasswordLabel.
  ///
  /// In zh, this message translates to:
  /// **'当前密码'**
  String get deleteAccountPasswordLabel;

  /// No description provided for @deleteAccountPasswordRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入密码'**
  String get deleteAccountPasswordRequired;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认注销'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In zh, this message translates to:
  /// **'注销失败，请稍后重试'**
  String get deleteAccountFailed;

  /// No description provided for @deleteAccountWrongPassword.
  ///
  /// In zh, this message translates to:
  /// **'密码不正确'**
  String get deleteAccountWrongPassword;

  /// No description provided for @deleteAccountUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前服务器版本不支持自助注销，请联系服务器管理员升级后再试'**
  String get deleteAccountUnsupported;

  /// No description provided for @aboutTitle.
  ///
  /// In zh, this message translates to:
  /// **'关于'**
  String get aboutTitle;

  /// No description provided for @aboutVersion.
  ///
  /// In zh, this message translates to:
  /// **'版本'**
  String get aboutVersion;

  /// No description provided for @aboutServer.
  ///
  /// In zh, this message translates to:
  /// **'服务器'**
  String get aboutServer;

  /// No description provided for @aboutContact.
  ///
  /// In zh, this message translates to:
  /// **'联系方式'**
  String get aboutContact;

  /// No description provided for @aboutAiSection.
  ///
  /// In zh, this message translates to:
  /// **'AI 服务'**
  String get aboutAiSection;

  /// No description provided for @aboutMapSection.
  ///
  /// In zh, this message translates to:
  /// **'地图服务'**
  String get aboutMapSection;

  /// No description provided for @aboutModel.
  ///
  /// In zh, this message translates to:
  /// **'模型'**
  String get aboutModel;

  /// No description provided for @aboutFilingNo.
  ///
  /// In zh, this message translates to:
  /// **'备案号'**
  String get aboutFilingNo;

  /// No description provided for @aboutApprovalNo.
  ///
  /// In zh, this message translates to:
  /// **'审图号'**
  String get aboutApprovalNo;

  /// No description provided for @aboutAiDisabled.
  ///
  /// In zh, this message translates to:
  /// **'当前服务器未启用 AI 推荐'**
  String get aboutAiDisabled;

  /// No description provided for @aboutMapDisabled.
  ///
  /// In zh, this message translates to:
  /// **'当前服务器未启用地图'**
  String get aboutMapDisabled;

  /// No description provided for @aboutLoadFailedHint.
  ///
  /// In zh, this message translates to:
  /// **'无法从服务器读取配置，以下仅显示应用信息'**
  String get aboutLoadFailedHint;

  /// No description provided for @aboutUpdatedAt.
  ///
  /// In zh, this message translates to:
  /// **'文档更新时间'**
  String get aboutUpdatedAt;

  /// No description provided for @aiNoticeTitle.
  ///
  /// In zh, this message translates to:
  /// **'关于 AI 推荐'**
  String get aiNoticeTitle;

  /// No description provided for @aiNoticeBody.
  ///
  /// In zh, this message translates to:
  /// **'「今日推荐」可能由服务器配置的 AI 生成。生成时会把你的偏好、营养目标与菜谱名称发送到服务器，由服务器管理员配置的模型服务处理；不使用 AI 时可在服务器端关闭。详情见「关于」页的 AI 服务说明。'**
  String get aiNoticeBody;

  /// No description provided for @aiNoticeViewAbout.
  ///
  /// In zh, this message translates to:
  /// **'查看 AI 服务信息'**
  String get aiNoticeViewAbout;

  /// No description provided for @aiNoticeOk.
  ///
  /// In zh, this message translates to:
  /// **'我知道了'**
  String get aiNoticeOk;

  /// No description provided for @aboutApprovalMissing.
  ///
  /// In zh, this message translates to:
  /// **'未填写（请在服务器「合规信息」中补全）'**
  String get aboutApprovalMissing;

  /// No description provided for @mapApprovalPending.
  ///
  /// In zh, this message translates to:
  /// **'审图号待补'**
  String get mapApprovalPending;

  /// No description provided for @aboutMobileVersion.
  ///
  /// In zh, this message translates to:
  /// **'移动端版本'**
  String get aboutMobileVersion;

  /// No description provided for @aboutServerVersion.
  ///
  /// In zh, this message translates to:
  /// **'服务端版本'**
  String get aboutServerVersion;

  /// No description provided for @aboutProjectHomepage.
  ///
  /// In zh, this message translates to:
  /// **'项目主页'**
  String get aboutProjectHomepage;

  /// No description provided for @aboutAuthorHomepage.
  ///
  /// In zh, this message translates to:
  /// **'作者主页'**
  String get aboutAuthorHomepage;

  /// No description provided for @aboutCopyright.
  ///
  /// In zh, this message translates to:
  /// **'版权'**
  String get aboutCopyright;

  /// No description provided for @aboutLinkOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开链接'**
  String get aboutLinkOpenFailed;

  /// No description provided for @aboutAppleMapName.
  ///
  /// In zh, this message translates to:
  /// **'Apple 地图'**
  String get aboutAppleMapName;

  /// No description provided for @aboutServerVersionMissing.
  ///
  /// In zh, this message translates to:
  /// **'未上报（服务端版本较旧，请升级后端）'**
  String get aboutServerVersionMissing;

  /// No description provided for @productSpecGroup.
  ///
  /// In zh, this message translates to:
  /// **'规格组'**
  String get productSpecGroup;

  /// No description provided for @productSpecGroupNone.
  ///
  /// In zh, this message translates to:
  /// **'不加入规格组'**
  String get productSpecGroupNone;

  /// No description provided for @productSpecGroupNew.
  ///
  /// In zh, this message translates to:
  /// **'新建规格组'**
  String get productSpecGroupNew;

  /// No description provided for @productSpecGroupHint.
  ///
  /// In zh, this message translates to:
  /// **'同商品不同规格可共享营养成分表'**
  String get productSpecGroupHint;

  /// No description provided for @productSimilarTitle.
  ///
  /// In zh, this message translates to:
  /// **'相似商品'**
  String get productSimilarTitle;

  /// No description provided for @productSimilarJoinGroup.
  ///
  /// In zh, this message translates to:
  /// **'加入规格组'**
  String get productSimilarJoinGroup;

  /// No description provided for @productSimilarOpen.
  ///
  /// In zh, this message translates to:
  /// **'查看'**
  String get productSimilarOpen;

  /// No description provided for @productSimilarAppendBarcode.
  ///
  /// In zh, this message translates to:
  /// **'追加条码'**
  String get productSimilarAppendBarcode;

  /// No description provided for @productSimilarMerge.
  ///
  /// In zh, this message translates to:
  /// **'合并'**
  String get productSimilarMerge;

  /// No description provided for @productSimilarBarcodeAppended.
  ///
  /// In zh, this message translates to:
  /// **'条码已追加'**
  String get productSimilarBarcodeAppended;

  /// No description provided for @productSpecGroupManage.
  ///
  /// In zh, this message translates to:
  /// **'商品规格组'**
  String get productSpecGroupManage;

  /// No description provided for @productSpecGroupCreate.
  ///
  /// In zh, this message translates to:
  /// **'新建规格组'**
  String get productSpecGroupCreate;

  /// No description provided for @productSpecGroupCreateForHint.
  ///
  /// In zh, this message translates to:
  /// **'「{name}」还没有规格组，新建后以它作为首个成员'**
  String productSpecGroupCreateForHint(Object name);

  /// No description provided for @productSpecGroupName.
  ///
  /// In zh, this message translates to:
  /// **'规格组名称'**
  String get productSpecGroupName;

  /// No description provided for @productSpecGroupIngredient.
  ///
  /// In zh, this message translates to:
  /// **'关联原料'**
  String get productSpecGroupIngredient;

  /// No description provided for @productSpecGroupEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有规格组'**
  String get productSpecGroupEmpty;

  /// No description provided for @productSpecGroupMemberCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个规格'**
  String productSpecGroupMemberCount(int count);

  /// No description provided for @productSpecGroupEditNutrition.
  ///
  /// In zh, this message translates to:
  /// **'编辑共享营养'**
  String get productSpecGroupEditNutrition;

  /// No description provided for @productSpecGroupDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除规格组'**
  String get productSpecGroupDelete;

  /// No description provided for @productSpecGroupDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定删除规格组「{name}」？'**
  String productSpecGroupDeleteConfirm(String name);

  /// No description provided for @productSpecGroupCreated.
  ///
  /// In zh, this message translates to:
  /// **'规格组已创建'**
  String get productSpecGroupCreated;

  /// No description provided for @productSpecGroupDeleted.
  ///
  /// In zh, this message translates to:
  /// **'规格组已删除'**
  String get productSpecGroupDeleted;

  /// No description provided for @productSpecGroupNoComparablePrice.
  ///
  /// In zh, this message translates to:
  /// **'无法按 kg/L 折算'**
  String get productSpecGroupNoComparablePrice;

  /// No description provided for @productSpecGroupPickProduct.
  ///
  /// In zh, this message translates to:
  /// **'选择商品（自动带入名称/营养）'**
  String get productSpecGroupPickProduct;

  /// No description provided for @productSpecGroupEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑规格组'**
  String get productSpecGroupEdit;

  /// No description provided for @productSpecGroupUpdated.
  ///
  /// In zh, this message translates to:
  /// **'规格组已更新'**
  String get productSpecGroupUpdated;

  /// No description provided for @productSpecAdopt.
  ///
  /// In zh, this message translates to:
  /// **'采用 {amount}{unit}'**
  String productSpecAdopt(Object amount, Object unit);

  /// No description provided for @productSpecAmount.
  ///
  /// In zh, this message translates to:
  /// **'规格数量'**
  String get productSpecAmount;

  /// No description provided for @productSpecUnit.
  ///
  /// In zh, this message translates to:
  /// **'规格单位'**
  String get productSpecUnit;

  /// No description provided for @productSpecUnitNone.
  ///
  /// In zh, this message translates to:
  /// **'无'**
  String get productSpecUnitNone;

  /// No description provided for @productSpecHint.
  ///
  /// In zh, this message translates to:
  /// **'包装单位（袋/包/盒…）手动选好，数量×标准单位如 1袋=1.2kg → 写入自定义单位并设为默认；散装三项留空即可'**
  String get productSpecHint;

  /// No description provided for @productSpecPairRequired.
  ///
  /// In zh, this message translates to:
  /// **'规格数量与单位需同时填写'**
  String get productSpecPairRequired;

  /// No description provided for @priceJinAnnotation.
  ///
  /// In zh, this message translates to:
  /// **'（= {value} 斤）'**
  String priceJinAnnotation(Object value);

  /// No description provided for @unitPrefMassJinAnnotation.
  ///
  /// In zh, this message translates to:
  /// **'质量数量附注斤'**
  String get unitPrefMassJinAnnotation;

  /// No description provided for @unitPrefMassJinAnnotationHint.
  ///
  /// In zh, this message translates to:
  /// **'记录里的质量类数量在整半斤时附注换算，如「500g（= 1 斤）」；仅影响显示'**
  String get unitPrefMassJinAnnotationHint;

  /// No description provided for @productCreateVariants.
  ///
  /// In zh, this message translates to:
  /// **'创建同组变体'**
  String get productCreateVariants;

  /// No description provided for @productCreateVariantsHint.
  ///
  /// In zh, this message translates to:
  /// **'将为「{name}」创建同规格组的变体商品（一行一个档名）'**
  String productCreateVariantsHint(Object name);

  /// No description provided for @productVariantsInputLabel.
  ///
  /// In zh, this message translates to:
  /// **'变体档名'**
  String get productVariantsInputLabel;

  /// No description provided for @productVariantsInputPlaceholder.
  ///
  /// In zh, this message translates to:
  /// **'普通\n有机\n霜打菜'**
  String get productVariantsInputPlaceholder;

  /// No description provided for @productCreateVariantsNote.
  ///
  /// In zh, this message translates to:
  /// **'名称 = 基底名 + 档名 + 源规格；复制规格与分组，不复制条码与别名'**
  String get productCreateVariantsNote;

  /// No description provided for @productVariantsCreated.
  ///
  /// In zh, this message translates to:
  /// **'已创建 {count} 个变体商品'**
  String productVariantsCreated(Object count);

  /// No description provided for @productCreateVariantsFailed.
  ///
  /// In zh, this message translates to:
  /// **'创建变体失败，请重试'**
  String get productCreateVariantsFailed;

  /// No description provided for @productsAggregateByGroup.
  ///
  /// In zh, this message translates to:
  /// **'按规格组聚合'**
  String get productsAggregateByGroup;

  /// No description provided for @productsGroupVariantsCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个档位（本页）'**
  String productsGroupVariantsCount(Object count);

  /// No description provided for @productSpecPackageUnit.
  ///
  /// In zh, this message translates to:
  /// **'包装单位'**
  String get productSpecPackageUnit;

  /// No description provided for @nutritionScanButton.
  ///
  /// In zh, this message translates to:
  /// **'拍照识别'**
  String get nutritionScanButton;

  /// No description provided for @nutritionScanTakePhoto.
  ///
  /// In zh, this message translates to:
  /// **'拍照'**
  String get nutritionScanTakePhoto;

  /// No description provided for @nutritionScanPickImage.
  ///
  /// In zh, this message translates to:
  /// **'选择照片'**
  String get nutritionScanPickImage;

  /// No description provided for @nutritionScanCropTitle.
  ///
  /// In zh, this message translates to:
  /// **'框选营养成分表'**
  String get nutritionScanCropTitle;

  /// No description provided for @nutritionScanRecognizing.
  ///
  /// In zh, this message translates to:
  /// **'识别中…'**
  String get nutritionScanRecognizing;

  /// No description provided for @nutritionScanRemaining.
  ///
  /// In zh, this message translates to:
  /// **'今日剩余 {count} 次'**
  String nutritionScanRemaining(int count);

  /// No description provided for @nutritionScanLimitReached.
  ///
  /// In zh, this message translates to:
  /// **'今天的 AI 使用次数已用完'**
  String get nutritionScanLimitReached;

  /// No description provided for @nutritionScanApplied.
  ///
  /// In zh, this message translates to:
  /// **'已识别 {count} 项营养成分，请核对后保存'**
  String nutritionScanApplied(int count);

  /// No description provided for @nutritionScanProductNameApplied.
  ///
  /// In zh, this message translates to:
  /// **'已按包装填入名称「{name}」，可修改'**
  String nutritionScanProductNameApplied(Object name);

  /// No description provided for @nutritionScanPickFailed.
  ///
  /// In zh, this message translates to:
  /// **'读取图片失败，请换一张试试'**
  String get nutritionScanPickFailed;

  /// No description provided for @nutritionScanFailed.
  ///
  /// In zh, this message translates to:
  /// **'识别失败，请稍后重试'**
  String get nutritionScanFailed;

  /// No description provided for @nutritionScanUnitMissing.
  ///
  /// In zh, this message translates to:
  /// **'未标注'**
  String get nutritionScanUnitMissing;

  /// No description provided for @nutritionScanPrivacy.
  ///
  /// In zh, this message translates to:
  /// **'照片会发送给 AI 服务，只用于本次识别'**
  String get nutritionScanPrivacy;

  /// No description provided for @nutritionScanWarnValueUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'「{name}」的数值无法辨认，未录入'**
  String nutritionScanWarnValueUnreadable(Object name);

  /// No description provided for @nutritionScanWarnUnitUnknown.
  ///
  /// In zh, this message translates to:
  /// **'「{name}」的单位无法辨认（{unit}），未录入'**
  String nutritionScanWarnUnitUnknown(Object name, Object unit);

  /// No description provided for @nutritionScanWarnDuplicate.
  ///
  /// In zh, this message translates to:
  /// **'「{name}」重复出现，只保留了第一处'**
  String nutritionScanWarnDuplicate(Object name);

  /// No description provided for @nutritionScanWarnBound.
  ///
  /// In zh, this message translates to:
  /// **'「{name}」标注的是「{bound}」，已按 {value} 录入，请核对'**
  String nutritionScanWarnBound(Object name, Object bound, Object value);

  /// No description provided for @nutritionScanWarnUnreadable.
  ///
  /// In zh, this message translates to:
  /// **'「{name}」没有识别出来，请手动补充'**
  String nutritionScanWarnUnreadable(Object name);

  /// No description provided for @nutritionScanWarnBasisFallback.
  ///
  /// In zh, this message translates to:
  /// **'营养基准无法辨认，已按「每 100 g」填写，请核对'**
  String get nutritionScanWarnBasisFallback;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
