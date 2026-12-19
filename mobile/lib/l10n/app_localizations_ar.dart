// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'لايف كالك - حاسبة تكاليف المعيشة';

  @override
  String get commonSave => 'حفظ';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get formExitUnsavedTitle => 'تجاهل التغييرات غير المحفوظة؟';

  @override
  String get formExitUnsavedBody => 'ما أدخلته لم يتم حفظه وسيُفقد عند الخروج.';

  @override
  String get formExitDiscard => 'تجاهل والخروج';

  @override
  String get commonUserInitial => '؟';

  @override
  String get appBrandShort => 'لايف كالك';

  @override
  String get appSigningIn => 'جارٍ تسجيل الدخول…';

  @override
  String get authServerUnavailable =>
      'يتعذر الاتصال بالخادم. تحقق من أنه يعمل ومن صحة العنوان وتوفر الشبكة، ثم أعد المحاولة.';

  @override
  String get authLoginTitle => 'تسجيل الدخول';

  @override
  String get authLoginSubtitle => 'أدخل بيانات حسابك';

  @override
  String get authUsername => 'اسم المستخدم';

  @override
  String get authPassword => 'كلمة المرور';

  @override
  String get authUsernameRequired => 'يرجى إدخال اسم المستخدم';

  @override
  String get authPasswordRequired => 'يرجى إدخال كلمة المرور';

  @override
  String get authLoginButton => 'تسجيل الدخول';

  @override
  String get authNoAccountRegister => 'ليس لديك حساب؟ أنشئ حسابًا';

  @override
  String get authServerNotConfigured => 'لم يتم تكوين الخادم';

  @override
  String get authChangeServer => 'تغيير الخادم';

  @override
  String get authRegisterTitle => 'إنشاء حساب';

  @override
  String get authUsernameMinLength => 'يجب ألا يقل اسم المستخدم عن 3 أحرف';

  @override
  String get authEmail => 'البريد الإلكتروني';

  @override
  String get authEmailRequired => 'يرجى إدخال البريد الإلكتروني';

  @override
  String get authEmailInvalid => 'أدخل بريدًا إلكترونيًا صحيحًا';

  @override
  String get authPhoneOptional => 'رقم الهاتف (اختياري)';

  @override
  String get authInviteCode => 'رمز الدعوة';

  @override
  String get authInviteCodeRequired => 'يرجى إدخال رمز الدعوة';

  @override
  String get authConfigLoadFailed =>
      'تعذر تحميل إعدادات التسجيل. تحقق من الشبكة ثم أعد المحاولة.';

  @override
  String get authRegisterButton => 'إنشاء حساب';

  @override
  String get authHaveAccountLogin => 'لديك حساب بالفعل؟ سجّل الدخول';

  @override
  String get authInviteCodeNowRequired =>
      'فشل التسجيل: الخادم يتطلب الآن رمز دعوة';

  @override
  String get authServerConfigSubtitle => 'حاسبة تكاليف المعيشة';

  @override
  String get authServerAddress => 'عنوان الخادم';

  @override
  String get authServerAddressHint => 'https://example.com';

  @override
  String get authServerAddressRequired => 'يرجى إدخال عنوان الخادم';

  @override
  String get authServerAddressHttpRequired =>
      'يجب أن يبدأ بـ http:// أو https://';

  @override
  String get authConnectionFailed => 'فشل الاتصال:';

  @override
  String get authConnect => 'اتصال';

  @override
  String get authCannotConnectServer =>
      'تعذر الاتصال بالخادم. تحقق من العنوان أو الشبكة ثم أعد المحاولة.';

  @override
  String get authLoginInvalidCredentials =>
      'اسم المستخدم أو كلمة المرور غير صحيحة';

  @override
  String get authLoginEndpointMissing =>
      'واجهة تسجيل الدخول غير موجودة. تحقق من إصدار الخادم.';

  @override
  String get authServerError => 'خطأ داخلي في الخادم. أعد المحاولة لاحقًا.';

  @override
  String get authLoginNetworkError =>
      'فشل تسجيل الدخول. تحقق من الشبكة ثم أعد المحاولة.';

  @override
  String get authLoginGenericError => 'فشل تسجيل الدخول. أعد المحاولة لاحقًا.';

  @override
  String authRegisterFailedDetail(Object detail) {
    return 'فشل التسجيل: $detail';
  }

  @override
  String get authRegisterInvalid => 'فشل التسجيل. تحقق من بيانات التسجيل.';

  @override
  String get authRegisterEndpointMissing =>
      'واجهة التسجيل غير موجودة. تحقق من إصدار الخادم.';

  @override
  String get authRegisterServerError => 'فشل التسجيل. أعد المحاولة لاحقًا.';

  @override
  String get authRegisterNetworkError =>
      'فشل التسجيل. تحقق من الشبكة ثم أعد المحاولة.';

  @override
  String get authRegisterGenericError => 'فشل التسجيل. أعد المحاولة لاحقًا.';

  @override
  String get authCropAvatar => 'قص الصورة الرمزية';

  @override
  String get authAvatarUpdated => 'تم تحديث الصورة الرمزية';

  @override
  String get authAvatarUploadFailed => 'فشل رفع الصورة الرمزية. أعد المحاولة.';

  @override
  String get authNoChangesToSave => 'لا توجد تغييرات للحفظ';

  @override
  String get authSaved => 'تم الحفظ';

  @override
  String get authSaveFailedRetry => 'فشل الحفظ. أعد المحاولة.';

  @override
  String get authSaveFailedCheckInput =>
      'فشل الحفظ. تحقق من المدخلات ثم أعد المحاولة.';

  @override
  String get authEditAccountTitle => 'تعديل الحساب';

  @override
  String get authTapChangeAvatar => 'انقر لتغيير الصورة الرمزية';

  @override
  String get authUsernameLabel => 'اسم المستخدم *';

  @override
  String get authUsernameLength => 'يجب أن يكون اسم المستخدم من 3 إلى 50 حرفًا';

  @override
  String get authNickname => 'الاسم المستعار';

  @override
  String get authNicknameMaxLength =>
      'لا يمكن أن يتجاوز الاسم المستعار 50 حرفًا';

  @override
  String get authEditEmailInvalid => 'أدخل بريدًا إلكترونيًا صحيحًا';

  @override
  String get authPhoneInvalid => 'أدخل رقم هاتف صحيحًا';

  @override
  String get authRegion => 'المنطقة';

  @override
  String get authChangePasswordOptional => 'تغيير كلمة المرور (اختياري)';

  @override
  String get authCurrentPassword => 'كلمة المرور الحالية';

  @override
  String get authCurrentPasswordRequired => 'أدخل كلمة المرور الحالية لتغييرها';

  @override
  String get authNewPassword => 'كلمة المرور الجديدة (6 أحرف على الأقل)';

  @override
  String get authNewPasswordMinLength =>
      'يجب ألا تقل كلمة المرور الجديدة عن 6 أحرف';

  @override
  String get authConfirmNewPassword => 'تأكيد كلمة المرور الجديدة';

  @override
  String get authPasswordsDoNotMatch => 'كلمتا المرور الجديدتان غير متطابقتين';

  @override
  String get authSaving => 'جارٍ الحفظ...';

  @override
  String get profileTitle => 'الملف الشخصي';

  @override
  String get profileAnonymousUser => 'المستخدم';

  @override
  String get profileSettings => 'الإعدادات';

  @override
  String get profileLanguage => 'اللغة';

  @override
  String get profileRegionalFormat => 'التنسيق الإقليمي';

  @override
  String get profileStartupPage => 'صفحة البدء';

  @override
  String get profileStartupPageHome => 'التوصيات';

  @override
  String get profileStartupPagePrices => 'التسعير';

  @override
  String get profileStartupPageRecipes => 'الوصفات';

  @override
  String get profileDefaultCurrency => 'العملة الافتراضية';

  @override
  String get profileFollowRegion => 'اتباع منطقتك';

  @override
  String get profileDefaultCalcScope => 'نطاق الحساب الافتراضي';

  @override
  String get profileCalcScopeAll => 'كل المناطق';

  @override
  String get profileCalcScopeCountry => 'البلد/المنطقة';

  @override
  String get profileCalcScopeProvince => 'المقاطعة';

  @override
  String get profileCalcScopeCity => 'المدينة';

  @override
  String get profileCalcScopeCounty => 'الحي';

  @override
  String get profileCustomCalcScopes => 'نطاقات الحساب المخصصة';

  @override
  String get profileCustomCalcScopesSubtitle =>
      'دمج مناطق متعددة في حساب التكلفة';

  @override
  String get calcScopeListTitle => 'نطاقات الحساب المخصصة';

  @override
  String get calcScopeAdd => 'نطاق جديد';

  @override
  String get calcScopeEdit => 'تعديل النطاق';

  @override
  String get calcScopeNameLabel => 'اسم النطاق';

  @override
  String get calcScopeNameHint => 'مثال: محيط مسقط الرأس';

  @override
  String get calcScopeNameRequired => 'يرجى إدخال اسم النطاق';

  @override
  String get calcScopeRegionsLabel => 'المناطق المحددة (يسمح بمزيج المستويات)';

  @override
  String get calcScopeAddRegion => 'إضافة المنطقة المحددة';

  @override
  String get calcScopeRegionAdded => 'تمت الإضافة';

  @override
  String get calcScopeNoRegion => 'لم يتم تحديد منطقة بعد';

  @override
  String get calcScopeEmptyTitle => 'لا توجد نطاقات مخصصة بعد';

  @override
  String get calcScopeEmptySubtitle => 'انقر الزر أسفل الشاشة للإنشاء';

  @override
  String get calcScopeDefaultBadge => 'افتراضي';

  @override
  String get calcScopeSetDefault => 'تعيين كنطاق الحساب الافتراضي';

  @override
  String get calcScopeDeleteTitle => 'حذف النطاق المخصص';

  @override
  String calcScopeDeleteMessage(Object name) {
    return 'حذف \"$name\"؟ سترتد الإعدادات الافتراضية التي تستخدم هذا النطاق.';
  }

  @override
  String get calcScopeSaved => 'تم الحفظ';

  @override
  String get calcScopeDeleted => 'تم الحذف';

  @override
  String get calcScopeDefaultSet => 'تم التعيين كنطاق حساب افتراضي';

  @override
  String get calcScopeRegionRequired => 'حدد منطقة واحدة على الأقل';

  @override
  String get calcScopeMoreActions => 'إجراءات أخرى';

  @override
  String get calcScopeOperationFailed => 'فشلت العملية، حاول مجددًا';

  @override
  String get profileUnitPreferences => 'تفضيلات الوحدات';

  @override
  String get profileNutritionGoals => 'أهداف التغذية';

  @override
  String get profileSaveButtonPosition => 'موضع زر الحفظ';

  @override
  String get saveButtonPositionTop => 'أعلى اليمين';

  @override
  String get saveButtonPositionBottom => 'أسفل الصفحة';

  @override
  String get saveButtonPositionHint => 'يُحفظ على هذا الجهاز فقط';

  @override
  String get saveButtonPositionDuoRailNote =>
      'إذا ظهر الشريط الجانبي، فسيظهر زر الحفظ دائمًا في الجزء العلوي من الشريط، أيًّا كان الخيار المحدد.';

  @override
  String get profileMyData => 'بياناتي';

  @override
  String get profileMyProposals => 'اقتراحاتي';

  @override
  String get profileMyPlaces => 'أماكني';

  @override
  String get profileLogout => 'تسجيل الخروج';

  @override
  String get localeOptionZhCN => '中文 (中国)';

  @override
  String get localeOptionEnUS => 'English (United States)';

  @override
  String get localeOptionAr => 'العربية';

  @override
  String get formatOptionFollowLanguage => 'Follow language';

  @override
  String get formatOptionZhCN => 'Chinese (China)';

  @override
  String get formatOptionZhTW => 'Chinese (Taiwan)';

  @override
  String get formatOptionEnUS => 'English (United States)';

  @override
  String get formatOptionEnGB => 'English (United Kingdom)';

  @override
  String get formatOptionJaJP => 'Japanese (Japan)';

  @override
  String get formatOptionDeDE => 'German (Germany)';

  @override
  String get formatOptionIdID => 'Indonesian (Indonesia)';

  @override
  String get formatOptionArEG => 'Arabic (Egypt)';

  @override
  String get profileCurrencyNameCNY => 'اليوان الصيني';

  @override
  String get profileCurrencyNameUSD => 'الدولار الأمريكي';

  @override
  String get profileCurrencyNameEUR => 'اليورو';

  @override
  String get profileCurrencyNameGBP => 'الجنيه الإسترليني';

  @override
  String get profileCurrencyNameJPY => 'الين الياباني';

  @override
  String get profileCurrencyNameHKD => 'الدولار الهونغ كونغي';

  @override
  String get profileCurrencyNameKRW => 'الوون الكوري الجنوبي';

  @override
  String get profileCurrencyNameSGD => 'الدولار السنغافوري';

  @override
  String get profileCurrencyNameAUD => 'الدولار الأسترالي';

  @override
  String get profileCurrencyNameCAD => 'الدولار الكندي';

  @override
  String get profileCurrencyNameTWD => 'الدولار التايواني الجديد';

  @override
  String get profileCurrencyNameTHB => 'البات التايلاندي';

  @override
  String get profileCurrencyNameMYR => 'الرينغيت الماليزي';

  @override
  String get profileCurrencyNameVND => 'الدونغ الفيتنامي';

  @override
  String get profileCurrencyNameRUB => 'الروبل الروسي';

  @override
  String get profileCurrencyNameAED => 'الدرهم الإماراتي';

  @override
  String get profileCurrencyNameBGN => 'الليف البلغاري';

  @override
  String get profileCurrencyNameBRL => 'الريال البرازيلي';

  @override
  String get profileCurrencyNameCHF => 'الفرنك السويسري';

  @override
  String get profileCurrencyNameCZK => 'الكورونا التشيكية';

  @override
  String get profileCurrencyNameDKK => 'الكرون الدنماركي';

  @override
  String get profileCurrencyNameHUF => 'الفورنت المجري';

  @override
  String get profileCurrencyNameIDR => 'الروبية الإندونيسية';

  @override
  String get profileCurrencyNameILS => 'الشيكل الإسرائيلي الجديد';

  @override
  String get profileCurrencyNameINR => 'الروبية الهندية';

  @override
  String get profileCurrencyNameISK => 'الكرونة الآيسلندية';

  @override
  String get profileCurrencyNameMXN => 'البيزو المكسيكي';

  @override
  String get profileCurrencyNameNOK => 'الكرونة النرويجية';

  @override
  String get profileCurrencyNameNZD => 'الدولار النيوزيلندي';

  @override
  String get profileCurrencyNamePHP => 'البيزو الفلبيني';

  @override
  String get profileCurrencyNamePLN => 'الزلوتي البولندي';

  @override
  String get profileCurrencyNameRON => 'الليو الروماني';

  @override
  String get profileCurrencyNameSEK => 'الكرونا السويدية';

  @override
  String get profileCurrencyNameTRY => 'الليرة التركية';

  @override
  String get profileCurrencyNameZAR => 'الراند الجنوب أفريقي';

  @override
  String get commonDelete => 'حذف';

  @override
  String get commonEdit => 'تعديل';

  @override
  String get commonRetry => 'إعادة المحاولة';

  @override
  String get commonLoading => 'جارٍ التحميل…';

  @override
  String get commonEmptyTitle => 'لا توجد بيانات بعد';

  @override
  String get commonClose => 'إغلاق';

  @override
  String get commonAdd => 'إضافة';

  @override
  String get commonApply => 'تطبيق';

  @override
  String get commonApplying => 'جارٍ التطبيق...';

  @override
  String get commonReset => 'إعادة تعيين';

  @override
  String get commonDone => 'تم';

  @override
  String get commonSaveFailedRetry => 'فشل الحفظ. أعد المحاولة.';

  @override
  String get commonSaving => 'جارٍ الحفظ...';

  @override
  String get commonSubmittedPendingReview =>
      'تم الإرسال. في انتظار مراجعة المسؤول.';

  @override
  String get commonListSeparator => '، ';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navPrices => 'الأسعار';

  @override
  String get navRecipes => 'الوصفات';

  @override
  String get navIngredients => 'المكونات';

  @override
  String get navProducts => 'المنتجات';

  @override
  String get navMerchants => 'المتاجر';

  @override
  String get navProfile => 'الملف الشخصي';

  @override
  String get navMore => 'المزيد';

  @override
  String get navFavorites => 'مفضلاتي';

  @override
  String get shortcutRecordPrice => 'تسجيل سعر';

  @override
  String get shortcutDailyRecommendation => 'اقتراحات اليوم';

  @override
  String get shortcutRecipes => 'الوصفات';

  @override
  String get aliasAddHelper => 'اضغط + للإضافة';

  @override
  String get aliasAdd => 'إضافة';

  @override
  String get regionSelect => 'اختر';

  @override
  String get regionCountry => 'البلد/المنطقة';

  @override
  String get regionProvince => 'المقاطعة';

  @override
  String get regionCity => 'المدينة';

  @override
  String get regionCounty => 'الحي';

  @override
  String get calcContextTooltip => 'المنطقة / نطاق الحساب / العملة';

  @override
  String get calcContextTitle => 'المنطقة / نطاق الحساب / العملة';

  @override
  String get calcAppliedForSession => 'تم التطبيق لهذه الجلسة';

  @override
  String get calcApplyFailed => 'تعذر التطبيق. أعد المحاولة.';

  @override
  String get calcResetToPersonal => 'إعادة التعيين إلى الإعدادات الشخصية';

  @override
  String pendingModificationReview(Object modifications) {
    return 'تعديل $modifications في انتظار مراجعة المسؤول';
  }

  @override
  String pendingDeletionReview(Object deletions) {
    return 'حذف $deletions في انتظار مراجعة المسؤول';
  }

  @override
  String pendingCombinedReview(Object modifications, Object deletions) {
    return 'في انتظار المراجعة: تعديل $modifications، حذف $deletions';
  }

  @override
  String get merchantPricesTitle => 'أسعار المتاجر';

  @override
  String get merchantLowest => 'الأقل';

  @override
  String get includeComputed => 'تضمين البديل';

  @override
  String get computedPrice => 'السعر المحتسب (بديل/مشتق)';

  @override
  String get computedSourceFallback => 'علاقة بديلة/احتياطية';

  @override
  String get computedSourceNameMatch => 'مطابقة منتج بالاسم';

  @override
  String get computedSourceRecipe => 'وصفة نصف مصنعة';

  @override
  String get computedSourceContains => 'تجميع المكونات التابعة';

  @override
  String get originalDirectPrice => 'السعر المباشر السابق';

  @override
  String get chartOverall => 'الإجمالي';

  @override
  String get chartByMerchant => 'حسب المتجر';

  @override
  String get nutritionTitle => 'القيم الغذائية';

  @override
  String nutritionPerBase(Object base) {
    return '(لكل $base)';
  }

  @override
  String get nutritionBasis => 'الأساس';

  @override
  String get nutritionBasisHint =>
      'طابق الملصق؛ الوحدات المخصصة مدعومة (مثل 1 كيس = 250 غ)';

  @override
  String get nutritionNoData => 'لا توجد بيانات غذائية';

  @override
  String get nutritionNoDataHint => 'استخدم زر التعديل في أعلى اليمين للإضافة';

  @override
  String get nutritionNutrient => 'العنصر الغذائي';

  @override
  String get nutritionQuantity => 'الكمية';

  @override
  String get nutritionUnit => 'الوحدة';

  @override
  String get nutritionCollapse => 'طي';

  @override
  String nutritionExpand(String count) {
    return 'عرض $count إضافي';
  }

  @override
  String get nutritionNrvExplanation =>
      'NRV = نسبة القيم المرجعية للعناصر الغذائية';

  @override
  String get nutritionEditTitle => 'تعديل القيم الغذائية';

  @override
  String get nutritionClearCustom => 'مسح القيم المخصصة';

  @override
  String get nutritionManualEdit => 'تحرير يدوي';

  @override
  String get nutritionConfirmMatch => 'تأكيد المطابقة';

  @override
  String get nutritionConfirmMatchDescription =>
      'سيتم استبدال بيانات التغذية الحالية بالغذاء المحدد من USDA. لا يمكن التراجع عن هذا الإجراء. هل تريد المتابعة؟';

  @override
  String get nutritionConfirmWrite => 'تأكيد الكتابة';

  @override
  String get nutritionUsdaLoadFailed => 'تعذر تحميل بيانات USDA';

  @override
  String get nutritionAtLeastOne => 'أدخل عنصرًا غذائيًا واحدًا على الأقل';

  @override
  String get nutritionBackToList => 'العودة إلى القائمة';

  @override
  String get nutritionSearchLabel => 'بحث (النص الأصلي أو المترجم)';

  @override
  String get nutritionUsdaSearchPrompt =>
      'أدخل كلمات مفتاحية للبحث في أغذية USDA';

  @override
  String nutritionUsdaResultDetail(
      Object description, Object dataType, String nutrientCount) {
    return '$description - $dataType - $nutrientCount عنصرًا غذائيًا';
  }

  @override
  String get nutritionAddNutrient => 'إضافة عنصر غذائي';

  @override
  String get nutritionNutrientEnergy => 'الطاقة';

  @override
  String get nutritionNutrientProtein => 'البروتين';

  @override
  String get nutritionNutrientFat => 'الدهون';

  @override
  String get nutritionNutrientCarbohydrate => 'الكربوهيدرات';

  @override
  String get nutritionNutrientDietaryFiber => 'الألياف الغذائية';

  @override
  String get nutritionNutrientSodium => 'الصوديوم';

  @override
  String get nutritionNutrientPotassium => 'البوتاسيوم';

  @override
  String get nutritionNutrientCalcium => 'الكالسيوم';

  @override
  String get nutritionNutrientIron => 'الحديد';

  @override
  String get nutritionNutrientZinc => 'الزنك';

  @override
  String get nutritionNutrientPhosphorus => 'الفوسفور';

  @override
  String get nutritionNutrientMagnesium => 'المغنيسيوم';

  @override
  String get nutritionNutrientVitaminA => 'فيتامين A';

  @override
  String get nutritionNutrientVitaminC => 'فيتامين C';

  @override
  String get nutritionNutrientVitaminB1 => 'فيتامين B1';

  @override
  String get nutritionNutrientVitaminB2 => 'فيتامين B2';

  @override
  String get nutritionNutrientVitaminB6 => 'فيتامين B6';

  @override
  String get nutritionNutrientVitaminB12 => 'فيتامين B12';

  @override
  String get nutritionNutrientVitaminD => 'فيتامين D';

  @override
  String get nutritionNutrientVitaminE => 'فيتامين E';

  @override
  String get nutritionNutrientVitaminK => 'فيتامين K';

  @override
  String get nutritionNutrientFolate => 'الفولات';

  @override
  String get nutritionNutrientNiacin => 'النياسين';

  @override
  String get nutritionNutrientCholesterol => 'الكوليسترول';

  @override
  String get nutritionNutrientSaturatedFat => 'الدهون المشبعة';

  @override
  String get nutritionNutrientSugar => 'السكر';

  @override
  String nutritionFromProductsTooltip(int count) {
    return 'غير مسجّل في المكوّن — متوسط مرجّح لتغذية $count من المنتجات التابعة';
  }

  @override
  String get nutritionNutrientTransFat => 'الدهون المتحولة';

  @override
  String get nutritionNutrientMonounsaturatedFat =>
      'الدهون الأحادية غير المشبعة';

  @override
  String get nutritionNutrientPolyunsaturatedFat =>
      'الدهون المتعددة غير المشبعة';

  @override
  String get entityLinksTitle => 'الربط والتحويل';

  @override
  String get entityLinksToSection => 'الربط بـ';

  @override
  String get entityLinksTargetType => 'نوع العنصر';

  @override
  String get entityLinksTargetPlaceholder => 'اختر منتجاً/مكوّناً';

  @override
  String get entityLinksUnitsEmpty =>
      'لا توجد وحدات متاحة. أضف وحدة في «الوحدات والكثافات» أولاً.';

  @override
  String get entityLinksConversionSection => 'علاقة التحويل';

  @override
  String get entityLinksSaveFailed => 'فشل الحفظ. حاول مرة أخرى.';

  @override
  String get entityLinksSelectTargetFirst => 'اختر عنصر الربط أولاً';

  @override
  String get entityLinksHint =>
      'الربط لا يدمج المنتجات/المكونات. السعر المباشر له الأولوية، ويُستخدم الربط فقط عند غياب السعر. مثال: 1 عبوة من 5 = 5 عبوات مفردة؛ 3 كجم فطر طازج = 1 كجم فطر مجفف.';

  @override
  String get entityLinksAdd => 'ربط';

  @override
  String get entityLinksAddTitle => 'إضافة ربط';

  @override
  String get entityLinksEmpty =>
      'لا توجد روابط بعد. اضغط «ربط» لإضافة تحويل، مثل «1 عبوة من 5 = 5 عبوات مفردة».';

  @override
  String get entityLinksSaved => 'تم حفظ الربط';

  @override
  String get entityLinksDelete => 'حذف الربط';

  @override
  String get entityLinksDeleteConfirm =>
      'حذف هذا الربط؟ لن يُستخدم في التحويل بعد الآن.';

  @override
  String get entityLinksDeleted => 'تم حذف الربط';

  @override
  String get entityLinksPending => 'بانتظار المراجعة';

  @override
  String get entityLinksEdit => 'تعديل الربط';

  @override
  String entityLinksReadOnlyScope(Object name) {
    return 'روابط المكوّن «$name» (للقراءة فقط)';
  }

  @override
  String get entityLinksCurrent => 'الحالي';

  @override
  String get entityLinksProduct => 'منتج';

  @override
  String get entityLinksIngredient => 'مكوّن';

  @override
  String get entityLinksSearch => 'ابحث عن منتج/مكوّن';

  @override
  String get entityLinksQuantity => 'الكمية';

  @override
  String get entityLinksUnit => 'الوحدة';

  @override
  String get entityLinksPreview => 'معاينة';

  @override
  String get entityLinksNote => 'ملاحظة (اختياري)';

  @override
  String get entityLinksNoPrice =>
      'لا يوجد سعر للطرف الآخر؛ سيتم حفظ التحويل فقط.';

  @override
  String entityLinksUnresolvable(Object unit, Object other) {
    return 'تعذر التحويل إلى غرام: اضبط وزن الوحدة لـ «$unit» أو «$other» أولاً.';
  }

  @override
  String get entityLinksTargetRequired => 'اختر منتجاً/مكوّناً للربط';

  @override
  String get entityLinksQuantityInvalid => 'يجب أن تكون الكميتان أكبر من 0';

  @override
  String get entityLinksUnitRequired => 'الوحدتان مطلوبتان';

  @override
  String get unitsScreenTitle => 'الوحدات والكثافات';

  @override
  String unitsScreenTitleWithName(Object name) {
    return '$name - الوحدات والكثافات';
  }

  @override
  String get unitsCustomTab => 'الوحدات المخصصة';

  @override
  String get unitsDensityTab => 'الكثافات';

  @override
  String get unitsAddTitle => 'إضافة وحدة';

  @override
  String get unitsEditTitle => 'تعديل الوحدة';

  @override
  String get unitsNameRequired => 'يرجى إدخال اسم الوحدة';

  @override
  String get unitsNameLabel => 'اسم الوحدة *';

  @override
  String get unitsConversionLabel => 'معامل التحويل (1 وحدة = كم وحدة)';

  @override
  String get unitsWeightLabel => 'الوزن (جم/وحدة)';

  @override
  String get unitsSetDefault => 'تعيين كوحدة افتراضية';

  @override
  String get unitsSave => 'حفظ الوحدة';

  @override
  String get unitsUnmappedTitle => 'وحدات بحاجة إلى إعداد (الافتراضي 100 جم)';

  @override
  String unitsUnmappedUsage(Object unit, String count) {
    return '$unit ($count استخدام)';
  }

  @override
  String unitsConversionDetail(Object unit, Object factor) {
    return '1 $unit = $factor وحدة';
  }

  @override
  String unitsWeightDetail(Object weight) {
    return '$weight جم / وحدة';
  }

  @override
  String get unitsVolumeLabel => 'الحجم لكل وحدة (mL)';

  @override
  String unitsVolumeDetail(Object volume, Object grams) {
    return '$volume mL (≈$grams g)';
  }

  @override
  String unitsVolumeDensityHint(Object density, Object grams) {
    return '≈$grams g عند الكثافة الحالية $density g/mL؛ عند عدم التحديد تُستخدم كثافة الماء';
  }

  @override
  String get unitsVolumeDensityHintEmpty =>
      'أدخل الحجم لكل وحدة لعرض الوزن المكافئ';

  @override
  String get unitsWeightValueLabel => 'الكمية';

  @override
  String get unitsWeightUnitLabel => 'الوحدة';

  @override
  String get unitsWeightUnitDefault => 'افتراضي (غم)';

  @override
  String unitsCustomUnitInherited(Object name) {
    return '$name (من المكوّن)';
  }

  @override
  String unitsCustomUnitOption(Object name) {
    return '$name (وحدة مخصصة)';
  }

  @override
  String unitsQuantityChain(Object unit, Object amount, Object weightUnit) {
    return '1 $unit = $amount $weightUnit';
  }

  @override
  String unitsQuantityVolumeChain(
      Object unit, Object amount, Object weightUnit, Object grams) {
    return '1 $unit = $amount $weightUnit (≈ $grams غم)';
  }

  @override
  String get unitsSelfReference => 'لا يمكن للوحدة المخصصة أن تشير إلى نفسها';

  @override
  String get unitsReferenceMissing => 'الوحدة المخصصة المرجعية غير موجودة';

  @override
  String get unitsDensityPresets => 'كثافات سوائل شائعة (kg/m³)';

  @override
  String get unitsPresetWater => 'ماء';

  @override
  String get unitsPresetMilk => 'حليب';

  @override
  String get unitsPresetCookingOil => 'زيت طهي';

  @override
  String get unitsPresetSoySauce => 'صلصة صويا';

  @override
  String get unitsPresetHoney => 'عسل';

  @override
  String get unitsDefault => 'افتراضي';

  @override
  String get unitsPendingReview => 'قيد المراجعة';

  @override
  String get unitsDeleteTitle => 'حذف الوحدة';

  @override
  String unitsDeleteMessage(Object unit) {
    return 'هل تريد حذف \"$unit\"؟';
  }

  @override
  String get unitsDensityRequired => 'يرجى إدخال كثافة صالحة';

  @override
  String get densityAddTitle => 'إضافة كثافة';

  @override
  String get densityLabel => 'الكثافة (كجم/م³) *';

  @override
  String get densityConditionLabel => 'وصف الحالة (مثل: مقطع / مسحوق، اختياري)';

  @override
  String get densitySave => 'حفظ الكثافة';

  @override
  String get densityDeleteTitle => 'حذف الكثافة';

  @override
  String get densityDeleteMessage => 'هل تريد حذف سجل الكثافة هذا؟';

  @override
  String get priceEditTitle => 'تعديل سجل السعر';

  @override
  String get priceRecordTitle => 'تسجيل سعر';

  @override
  String get priceMerchantLabel => 'المتجر';

  @override
  String get priceProductLabel => 'المنتج';

  @override
  String get priceProductRequired => 'اختر منتجًا';

  @override
  String get priceLabel => 'السعر';

  @override
  String get priceCurrencyLabel => 'العملة';

  @override
  String get priceQuantityLabel => 'الكمية';

  @override
  String get priceUnitLabel => 'الوحدة';

  @override
  String get priceIncludeInSpending => 'احتسابه في الإنفاق';

  @override
  String get priceIncludeInSpendingDescription =>
      'يمثل هذا السجل شراءً فعليًا وسيُستخدم في حساب الإنفاق';

  @override
  String get priceRecordedAt => 'وقت التسجيل';

  @override
  String get priceNotesLabel => 'ملاحظات';

  @override
  String get priceNotesHint => 'ملاحظات (اختياري)';

  @override
  String get priceValidRequired => 'يرجى إدخال سعر صالح';

  @override
  String get priceQuantityRequired => 'يرجى إدخال كمية صالحة';

  @override
  String get priceSearchHint => 'ابحث عن المنتجات...';

  @override
  String get priceMoreActions => 'مزيد من الإجراءات';

  @override
  String priceDeleteRecordMessage(Object name, Object price) {
    return 'حذف سجل السعر لـ \"$name\" ($price)؟';
  }

  @override
  String get priceListEmptySubtitle =>
      'انقر على الزر في الركن السفلي الأيمن لتسجيل أول سعر';

  @override
  String get priceFilterTitle => 'خيارات التصفية';

  @override
  String get priceFilterAllMerchants => 'كل المتاجر';

  @override
  String get priceFilterRecordType => 'نوع السجل';

  @override
  String get priceRecordTypePurchase => 'شراء';

  @override
  String get priceRecordTypePrice => 'مقارنة';

  @override
  String get priceFilterDateRange => 'نطاق التاريخ';

  @override
  String get priceFilterStart => 'البداية';

  @override
  String get priceFilterEnd => 'النهاية';

  @override
  String get priceAddRecordTitle => 'إضافة سجل سعر';

  @override
  String get priceProductNameLabel => 'اسم المنتج';

  @override
  String get priceProductNameHint => 'ابحث أو أدخل اسم منتج جديد';

  @override
  String get priceScanProductTooltip => 'مسح المنتج';

  @override
  String get priceBarcodeNotFoundTitle => 'لم يتم العثور على منتج محلي';

  @override
  String get priceNameLabel => 'الاسم';

  @override
  String get priceBarcodeLookupFailed =>
      'فشل البحث عن الرمز الشريطي. حاول مجددًا.';

  @override
  String get priceBarcodeSearching => 'جارٍ البحث عن معلومات المنتج...';

  @override
  String priceNoProductFoundCreate(String name) {
    return 'لم يتم العثور على «$name»، انقر لإضافة منتج';
  }

  @override
  String get quickFillTitle => 'تعبئة سريعة';

  @override
  String get quickFillSelectMerchant => 'اختيار المتجر';

  @override
  String get quickFillMerchantSearchHint => 'ابحث عن متجر أو اختره';

  @override
  String get quickFillNoHistoryProducts => 'لا توجد منتجات تاريخية بعد';

  @override
  String get quickFillNewProduct => 'منتج جديد';

  @override
  String get quickFillProductHeader => 'المنتج';

  @override
  String get quickFillUnitPriceHeader => 'سعر الوحدة';

  @override
  String get quickFillSaveAll => 'حفظ جميع الأسعار';

  @override
  String quickFillSavedCount(Object count) {
    return 'تم حفظ $count سجلات';
  }

  @override
  String get pricePasteImportTooltip => 'لصق واستيراد';

  @override
  String get pricePasteImportTitle => 'لصق واستيراد الأسعار';

  @override
  String get priceCopyTemplate => 'نسخ القالب';

  @override
  String get priceTemplateCopied => 'تم نسخ القالب';

  @override
  String get pricePasteTextLabel =>
      'الصق نص الأسعار\n(سطر لكل عنصر، الصيغة: الاسم السعر[/الوحدة])';

  @override
  String get pricePasteHint =>
      'كرفس 1.88\nفطر 4/bag\nتوفو 5.18/kg\nنشا بطاطس 2.5/200g';

  @override
  String get priceParseAndMatch => 'تحليل ومطابقة';

  @override
  String pricePasteSummary(Object matched, Object unmatched, Object invalid) {
    return 'تمت المطابقة $matched · قيد المعالجة $unmatched · غير معروف $invalid';
  }

  @override
  String pricePasteImporting(Object current, Object total) {
    return 'جارٍ الاستيراد $current/$total...';
  }

  @override
  String pricePasteImportAll(Object count) {
    return 'استيراد الكل ($count سجلات)';
  }

  @override
  String pricePasteImportComplete(Object success, Object fail) {
    return 'اكتمل الاستيراد: نجح $success وفشل $fail';
  }

  @override
  String pricePasteFailures(Object items) {
    return 'فشل: $items';
  }

  @override
  String get pricePasteErrorEmptyLine => 'سطر فارغ';

  @override
  String get pricePasteErrorCommentLine => 'سطر تعليق';

  @override
  String get pricePasteErrorUnrecognized => 'تنسيق غير معروف';

  @override
  String get pricePasteErrorEmptyName => 'اسم المنتج فارغ';

  @override
  String get pricePasteErrorInvalidPrice => 'سعر غير صالح';

  @override
  String pricePasteInvalidLine(Object error) {
    return '($error)';
  }

  @override
  String pricePasteInvalidNamedLine(Object name, Object error) {
    return '$name ($error)';
  }

  @override
  String get pricePasteLinkExisting => 'ربط منتج موجود';

  @override
  String get pricePasteLinkIngredient => 'ربط إلى مكوّن';

  @override
  String get pricePasteSearchIngredients => 'ابحث عن المكوّنات...';

  @override
  String get pricePasteCreateSameIngredientProduct =>
      'إنشاء مكوّن ومنتج بنفس الاسم';

  @override
  String get ingredientCategoryGrains => 'الحبوب';

  @override
  String get ingredientCategoryVegetables => 'الخضروات';

  @override
  String get ingredientCategoryFruits => 'الفواكه';

  @override
  String get ingredientCategoryMeat => 'اللحوم';

  @override
  String get ingredientCategorySeafood => 'المأكولات البحرية';

  @override
  String get ingredientCategoryEggs => 'البيض';

  @override
  String get ingredientCategoryDairy => 'الألبان';

  @override
  String get ingredientCategorySoy => 'الصويا';

  @override
  String get ingredientCategorySeasoning => 'التوابل';

  @override
  String get ingredientCategoryOil => 'الزيوت';

  @override
  String get ingredientCategoryNuts => 'المكسرات';

  @override
  String get ingredientCategoryBeverages => 'المشروبات';

  @override
  String get ingredientCategoryOthers => 'أخرى';

  @override
  String get journeyFilters => 'الفلاتر';

  @override
  String get journeyConfirm => 'موافق';

  @override
  String get journeyClear => 'مسح';

  @override
  String get journeyRefresh => 'تحديث';

  @override
  String get journeyRecordPrice => 'تسجيل سعر';

  @override
  String get journeyLoadMore => 'تحميل المزيد';

  @override
  String get journeyUnknownMerchant => 'متجر غير معروف';

  @override
  String get journeyBasicInformation => 'المعلومات الأساسية';

  @override
  String get journeyLatestPrice => 'أحدث سعر';

  @override
  String get journeyNoPriceData => 'لا توجد بيانات أسعار';

  @override
  String get journeyPriceRecords => 'سجلات الأسعار';

  @override
  String get journeyAddRecord => 'إضافة سجل';

  @override
  String get journeyNoPriceRecords => 'لا توجد سجلات أسعار';

  @override
  String get journeyCreatedAt => 'وقت الإنشاء';

  @override
  String get journeyUpdated => 'تم التحديث';

  @override
  String get journeyUpdateFailed => 'فشل التحديث. حاول مجددًا.';

  @override
  String get journeyDeleted => 'تم الحذف';

  @override
  String get journeyDeleteFailed => 'فشل الحذف. حاول مجددًا.';

  @override
  String get journeyDeleteRecordTitle => 'حذف السجل';

  @override
  String journeyDeleteRecordMessage(Object name) {
    return 'حذف سجل السعر لـ \"$name\"؟';
  }

  @override
  String get journeyDeleteThisRecordMessage => 'حذف سجل السعر هذا؟';

  @override
  String get journeyDeleteProductTitle => 'حذف المنتج';

  @override
  String journeyDeleteProductMessage(Object name) {
    return 'حذف المنتج \"$name\"؟';
  }

  @override
  String get journeyDeleteProposalSubmitted =>
      'تم إرسال اقتراح الحذف بانتظار مراجعة المسؤول';

  @override
  String get journeyProductDeleted => 'تم حذف المنتج';

  @override
  String get journeyPendingNutrition => 'التغذية';

  @override
  String get journeyPendingCustomUnits => 'وحدات مخصصة';

  @override
  String get journeyPendingDensity => 'الكثافة';

  @override
  String get journeyPendingHierarchy => 'التسلسل الهرمي';

  @override
  String get journeyBasicInfoSaved => 'تم حفظ المعلومات الأساسية';

  @override
  String get journeyEditSubmitted => 'تم إرسال التعديل بانتظار مراجعة المسؤول';

  @override
  String get journeyRelatedProducts => 'المنتجات المرتبطة';

  @override
  String get journeyNoRelatedProducts => 'لا توجد منتجات مرتبطة';

  @override
  String get journeyRelatedRecipes => 'الوصفات المرتبطة';

  @override
  String get journeyNoRelatedRecipes => 'لا توجد وصفات مرتبطة';

  @override
  String journeyUsage(Object usage) {
    return 'الاستخدام $usage';
  }

  @override
  String journeyServings(String count) {
    return '$count حصة';
  }

  @override
  String get journeyNoHierarchy => 'لا يوجد تسلسل هرمي';

  @override
  String journeyRelationStrength(String value) {
    return 'القوة: $value';
  }

  @override
  String get journeyAdjustStrength => 'تعديل القوة';

  @override
  String get ingredientDetailTitle => 'تفاصيل المكوّن';

  @override
  String get ingredientPendingName => 'الاسم';

  @override
  String get ingredientPendingCategory => 'الفئة';

  @override
  String get ingredientPendingAliases => 'الأسماء البديلة';

  @override
  String get ingredientTitle => 'المكوّنات';

  @override
  String get ingredientChip => 'مكوّن';

  @override
  String get productChip => 'منتج';

  @override
  String get ingredientSearch => 'ابحث عن المكوّنات...';

  @override
  String get ingredientEmptyTitle => 'لا توجد مكوّنات';

  @override
  String get ingredientEmptySubtitle =>
      'انقر على الزر في الركن السفلي الأيمن لإضافة أول مكوّن';

  @override
  String get ingredientNoLinkedProducts =>
      'لا يوجد منتج مرتبط بهذا المكوّن. أضف منتجًا أولاً.';

  @override
  String get ingredientPriceRecorded => 'تم تسجيل السعر';

  @override
  String get ingredientRecordPriceFailed => 'تعذر تسجيل السعر. حاول مجددًا.';

  @override
  String get ingredientCategory => 'الفئة';

  @override
  String get ingredientNoCategories => 'لا توجد فئات';

  @override
  String get ingredientSpecialConditions => 'شروط خاصة';

  @override
  String get ingredientConditionNoPrice => 'لا يوجد سعر مُصان';

  @override
  String get ingredientConditionNoRecentPrice =>
      'لم يُسجَّل سعر لأي منتج خلال الشهر الماضي';

  @override
  String get productConditionNoRecentPrice => 'لا يوجد سعر خلال الشهر الماضي';

  @override
  String get ingredientConditionNoNutrition => 'لا توجد بيانات تغذية مُعدة';

  @override
  String get ingredientConditionSinglePrice => 'سجل سعر واحد فقط';

  @override
  String get ingredientConditionSingleMerchant => 'متجر واحد فقط لديه أسعار';

  @override
  String get ingredientConditionNoRecipe => 'لا توجد وصفة مرتبطة';

  @override
  String get ingredientConditionNoProduct => 'لا يوجد منتج فرعي';

  @override
  String get ingredientMakingSource => 'مصدر التحضير';

  @override
  String ingredientMadeFrom(Object name) {
    return 'مُحضّر من \"$name\"';
  }

  @override
  String get ingredientAddTitle => 'إضافة مكوّن';

  @override
  String get ingredientEditTitle => 'تعديل المكوّن';

  @override
  String get ingredientName => 'اسم المكوّن';

  @override
  String get ingredientAliases => 'الأسماء البديلة';

  @override
  String get ingredientUncategorized => 'غير مصنف';

  @override
  String get ingredientCategoriesLoading => 'جارٍ تحميل الفئات...';

  @override
  String get ingredientCategoriesLoadFailed => 'تعذر تحميل الفئات';

  @override
  String get ingredientLoadFailed => 'تعذر تحميل المكوّن. حاول مجددًا.';

  @override
  String get ingredientNameRequired => 'اسم المكوّن مطلوب';

  @override
  String get ingredientCreated => 'تم إنشاء المكوّن';

  @override
  String get ingredientManageRelations => 'إدارة العلاقات';

  @override
  String get ingredientRelationGraph => 'مخطط العلاقات';

  @override
  String get ingredientRelationList => 'قائمة العلاقات';

  @override
  String get ingredientDeleteRelation => 'حذف العلاقة';

  @override
  String get ingredientDeleteRelationMessage => 'حذف علاقة التسلسل الهرمي هذه؟';

  @override
  String get ingredientSelectRelation => 'اختر مكوّنًا';

  @override
  String get ingredientAddRelation => 'إضافة علاقة تسلسل هرمي';

  @override
  String get ingredientAdjustRelationStrength => 'تعديل قوة العلاقة';

  @override
  String get ingredientChangeToAddRelation => 'التبديل إلى إضافة علاقة';

  @override
  String get ingredientSearchRelation => 'ابحث عن مكوّن *';

  @override
  String get ingredientRelationType => 'نوع العلاقة';

  @override
  String get ingredientSaveRelation => 'حفظ العلاقة';

  @override
  String get ingredientRelationContains => 'يحتوي';

  @override
  String get ingredientRelationSubstitutable => 'قابل للتبديل';

  @override
  String get ingredientRelationFallback => 'بديل عند الغياب';

  @override
  String ingredientRelationFallbackName(int id) {
    return 'مكوّن #$id';
  }

  @override
  String get productTitle => 'المنتجات';

  @override
  String get productSearch => 'ابحث عن المنتجات...';

  @override
  String get productEmptyTitle => 'لا توجد منتجات';

  @override
  String get productEmptySubtitle =>
      'انقر على الزر في الركن السفلي الأيمن لإضافة أول منتج';

  @override
  String get productNoBrand => 'بدون علامة تجارية';

  @override
  String get productPriceRecorded => 'تم تسجيل السعر';

  @override
  String get productLinkedIngredient => 'المكوّن المرتبط';

  @override
  String get productIngredientCategory => 'فئة المكوّن';

  @override
  String get productBrand => 'العلامة التجارية';

  @override
  String get productSpecialConditions => 'شروط خاصة';

  @override
  String get productAllIngredients => 'كل المكوّنات';

  @override
  String get productAllBrands => 'كل العلامات التجارية';

  @override
  String get productEditBasicInfo => 'تعديل المعلومات الأساسية';

  @override
  String get productAddTitle => 'إضافة منتج';

  @override
  String get productEditTitle => 'تعديل المنتج';

  @override
  String get productName => 'اسم المنتج *';

  @override
  String get productSearchIngredient => 'ابحث واختر مكوّنًا مرتبطًا *';

  @override
  String get productCreateSameName => 'إضافة مكوّن مطابق';

  @override
  String get productCreateSameNameHint =>
      'بعد التفعيل املأ اسم المكوّن وفئته وأسمائه البديلة أدناه؛ اترك الاسم فارغًا لاستخدام اسم المنتج.';

  @override
  String get productNewIngredientNameHint => 'اتركه فارغًا لاستخدام اسم المنتج';

  @override
  String get productBarcode => 'الرمز الشريطي';

  @override
  String get productScanBarcode => 'مسح الرمز الشريطي';

  @override
  String get productBarcodeNotFound =>
      'لم يتم العثور على معلومات منتج لهذا الرمز الشريطي؛ املأها يدويًا.';

  @override
  String productBarcodeExists(String name) {
    return 'هذا الرمز الشريطي يخص المنتج \"$name\" بالفعل، لا حاجة لإعادة إنشائه.';
  }

  @override
  String get productTags => 'الوسوم';

  @override
  String get productLookupLoading => 'جارٍ البحث عن معلومات المنتج...';

  @override
  String get productLoadFailed => 'تعذر تحميل المنتج. حاول مجددًا.';

  @override
  String get productNameRequired => 'اسم المنتج مطلوب';

  @override
  String get productSelectIngredientOrCreate =>
      'اختر مكوّنًا مرتبطًا أو فعّل \"إضافة مكوّن مطابق\".';

  @override
  String get productCreateIngredientFailed => 'فشل إنشاء المكوّن';

  @override
  String get productCreated => 'تم إنشاء المنتج';

  @override
  String get productDraftUnitsButton => 'وحدات مخصصة';

  @override
  String productDraftUnitsButtonCount(int count) {
    return 'وحدات مخصصة ($count)';
  }

  @override
  String get productDraftNutritionButton => 'المعلومات الغذائية';

  @override
  String productDraftNutritionButtonCount(int count) {
    return 'المعلومات الغذائية ($count)';
  }

  @override
  String productDraftSavedTogether(Object target) {
    return 'املأ هنا، وسيُحفظ كل شيء مع $target عند الحفظ';
  }

  @override
  String get productDraftTargetProduct => 'المنتج';

  @override
  String get productDraftTargetIngredient => 'المكوّن';

  @override
  String productDraftExtrasSaved(Object target, int units, int nutrients) {
    return 'تم حفظ $target مع $units وحدة مخصصة و$nutrients عنصرًا غذائيًا';
  }

  @override
  String productDraftExtrasPending(Object target) {
    return 'تم حفظ $target؛ وأُرسلت الوحدات/المعلومات الغذائية للمراجعة';
  }

  @override
  String productDraftUnitCycle(Object names) {
    return 'تحتوي الوحدات المخصصة على مرجع دائري ولم تُحفظ: $names';
  }

  @override
  String productDraftUnitRefMissing(Object names) {
    return 'الوحدة المخصصة المرجعية لم تُحفظ (قد تكون قيد المراجعة)، وتم تخطيها: $names';
  }

  @override
  String productDraftUnitFailed(Object name, Object detail) {
    return 'فشل حفظ الوحدة المخصصة \"$name\": $detail';
  }

  @override
  String productDraftNutritionFailed(Object detail) {
    return 'فشل حفظ المعلومات الغذائية: $detail';
  }

  @override
  String productDanglingUnitsRetargeted(Object names) {
    return 'كانت هذه الوحدات المخصصة تشير إلى وحدات غير موجودة في المكوّن الجديد، وأصبحت الآن تشير إلى الوحدة التي تحمل الاسم نفسه: $names';
  }

  @override
  String productDanglingUnitsRemoved(Object names) {
    return 'تمت إزالة الوحدات المخصصة التي تشير إلى وحدات غير موجودة في المكوّن الجديد: $names';
  }

  @override
  String productDanglingUnitsRemovePending(Object names) {
    return 'تم إرسال طلب إزالة الوحدات المخصصة التي تشير إلى وحدات غير موجودة في المكوّن الجديد (قيد المراجعة): $names';
  }

  @override
  String get productDetailTitle => 'تفاصيل المنتج';

  @override
  String get productPendingName => 'الاسم';

  @override
  String get productPendingBrand => 'العلامة التجارية';

  @override
  String get productPendingBarcode => 'الرمز الشريطي';

  @override
  String get productPendingLinkedIngredient => 'المكوّن المرتبط';

  @override
  String get productPendingAliases => 'الأسماء البديلة';

  @override
  String get productPendingTags => 'الوسوم';

  @override
  String get merchantTitle => 'المتاجر';

  @override
  String get merchantDetailTitle => 'تفاصيل المتجر';

  @override
  String get merchantAddTitle => 'إضافة متجر';

  @override
  String get merchantEditTitle => 'تعديل المتجر';

  @override
  String get merchantCreateButton => 'إنشاء';

  @override
  String get merchantSaved => 'تم حفظ المتجر';

  @override
  String get merchantCreated => 'تم إنشاء المتجر';

  @override
  String merchantSaveFailed(Object error) {
    return 'فشل الحفظ: $error';
  }

  @override
  String get merchantSearch => 'ابحث عن المتاجر...';

  @override
  String get merchantNoAddress => 'لا يوجد عنوان';

  @override
  String get merchantUnnamed => 'متجر بدون اسم';

  @override
  String get merchantShowMap => 'عرض الخريطة';

  @override
  String get merchantHideMap => 'إخفاء الخريطة';

  @override
  String get merchantShowClosed => 'عرض المتاجر المغلقة';

  @override
  String get merchantShowOtherRegions => 'عرض متاجر المناطق الأخرى';

  @override
  String get merchantShowOtherRegionsHint =>
      'يشمل جميع المناطق ولا يتأثر بنطاق الحساب';

  @override
  String get favoritesAdd => 'إضافة للمفضلة';

  @override
  String get favoritesRemove => 'إزالة من المفضلة';

  @override
  String get favoritesRemoved => 'تمت الإزالة من المفضلة';

  @override
  String get favoritesAddFailed => 'فشل الإضافة للمفضلة';

  @override
  String get favoritesRemoveFailed => 'فشل إزالة المفضلة';

  @override
  String get favoritesOnlyFilter => 'مفضلتي فقط';

  @override
  String get favoritesEmpty => 'لا توجد مفضلات بعد';

  @override
  String get favoritesTabIngredients => 'المكونات';

  @override
  String get favoritesTabProducts => 'المنتجات';

  @override
  String get favoritesTabRecipes => 'الوصفات';

  @override
  String get favoritesTabMerchants => 'المتاجر';

  @override
  String get merchantFavoritesOnly => 'المفضلة فقط';

  @override
  String get merchantNoMaintainedPrice => 'لا يوجد سعر مُصان';

  @override
  String get merchantFilterTitle => 'خيارات التصفية';

  @override
  String get merchantDeleteTitle => 'حذف المتجر';

  @override
  String merchantDeleteMessage(Object name) {
    return 'هل تريد حذف المتجر \"$name\"؟';
  }

  @override
  String get merchantDeleted => 'تم حذف المتجر';

  @override
  String get merchantFavorite => 'إضافة إلى المفضلة';

  @override
  String get merchantRemoveFavorite => 'إزالة من المفضلة';

  @override
  String get merchantLocateOnMap => 'تحديد الموقع على الخريطة';

  @override
  String get merchantNoLocationSet => 'لا يوجد موقع محدد';

  @override
  String get merchantLocation => 'الموقع';

  @override
  String get merchantLocationPickerTitle =>
      'الموقع (انقر على الخريطة للاختيار، اختياري)';

  @override
  String get merchantIsOpen => 'مفتوح';

  @override
  String get merchantOpen => 'مفتوح';

  @override
  String get merchantClosed => 'مغلق';

  @override
  String get merchantStatus => 'حالة العمل';

  @override
  String get merchantNoFavoriteMerchants => 'لا توجد متاجر مفضلة';

  @override
  String get merchantNoFavoriteMerchantsHint => 'ستظهر المتاجر المفضلة هنا';

  @override
  String get merchantNoMerchants => 'لا توجد متاجر';

  @override
  String get merchantNoMerchantsHint =>
      'انقر على الزر في الركن السفلي الأيمن لإضافة أول متجر';

  @override
  String get merchantName => 'الاسم';

  @override
  String get merchantNameOptional => 'اسم المتجر (اختياري)';

  @override
  String get merchantAddress => 'العنوان';

  @override
  String get appleMapsMatches => 'مطابقة خرائط Apple';

  @override
  String get merchantDefaultCurrency => 'العملة الافتراضية';

  @override
  String get merchantCurrencyFollowRegion => 'متابعة المنطقة';

  @override
  String get merchantProductPrices => 'أسعار المنتجات';

  @override
  String get merchantNoProductPrices => 'لا توجد أسعار منتجات لهذا المتجر بعد';

  @override
  String get mapLayerSwitch => 'تبديل نمط الخريطة';

  @override
  String get mapLayerStandard => 'قياسي';

  @override
  String get mapLayerSatellite => 'قمر صناعي';

  @override
  String get mapLayerAmap => 'أماب';

  @override
  String get mapLayerTencent => 'تنسنت';

  @override
  String get mapLayerOsm => 'OSM';

  @override
  String get mapAllMerchants => 'كل المتاجر';

  @override
  String get mapChooseSavedPlace => 'اختر مكانًا محفوظًا';

  @override
  String get mapClearLocation => 'مسح الموقع';

  @override
  String get mapLocateCurrentLocation => 'تحديد الموقع الحالي';

  @override
  String get mapLocateAndChoose => 'حدد الموقع الحالي واختره';

  @override
  String get mapNoMerchantLocations => 'لا توجد مواقع متاجر';

  @override
  String get mapNoMerchantLocationsHint =>
      'لا يمكن عرض المتاجر بدون إحداثيات على الخريطة';

  @override
  String get mapLatitude => 'خط العرض';

  @override
  String get mapLongitude => 'خط الطول';

  @override
  String get mapTapToPickLocation => 'انقر على الخريطة لتحديد الموقع';

  @override
  String get mapLocationServiceDisabled =>
      'خدمة الموقع معطلة. فعّلها في إعدادات النظام.';

  @override
  String get mapLocationPermissionDenied => 'تم رفض إذن الموقع';

  @override
  String get mapLocationPermissionDeniedForever =>
      'إذن الموقع محظور بشكل دائم. فعّله في إعدادات النظام.';

  @override
  String get mapLocationTimeout => 'انتهت مهلة تحديد الموقع. حاول مجددًا.';

  @override
  String get mapLocationFailed => 'تعذر تحديد الموقع. حاول مجددًا.';

  @override
  String get mapMerchantClosedSuffix => ' (مغلق)';

  @override
  String get commonGotIt => 'فهمت';

  @override
  String get homeTodayTitle => 'توصيات اليوم';

  @override
  String get homeGenerating => 'جارٍ إنشاء توصيات اليوم…';

  @override
  String get homeEmpty =>
      'لا توجد توصيات بعد. انقر زر التحديث لإنشاء توصيات اليوم.';

  @override
  String get mealsAiGenerated => 'مُنشأ بالذكاء الاصطناعي';

  @override
  String get mealsChangeMeal => 'تغيير الوجبة';

  @override
  String get mealsChangeDish => 'تبديل الطبق';

  @override
  String get mealsRoleStaple => 'نشويات';

  @override
  String get mealsRoleMain => 'طبق رئيسي';

  @override
  String get mealsRoleSide => 'طبق جانبي';

  @override
  String get mealsRoleSoup => 'حساء';

  @override
  String get mealsRoleDrink => 'مشروب';

  @override
  String get mealsPreferenceChip => 'التفضيل: ';

  @override
  String get mealsPreferencePlaceholder => 'تفضيل من سطر واحد (مثل: شيء خفيف)';

  @override
  String get mealsApplyPreference => 'تطبيق';

  @override
  String get mealsPreferenceTargetCurrent => 'الوجبة الحالية';

  @override
  String get mealsPreferenceTargetAll => 'الوجبات الثلاث';

  @override
  String get mealsPreferenceApplied => 'أعيد التركيب وفق تفضيلك';

  @override
  String get mealsEstimatedToday => 'تقدير اليوم';

  @override
  String get chartsAverage => 'المتوسط';

  @override
  String get chartsRange => 'النطاق';

  @override
  String get plansDays => 'يوم';

  @override
  String get navPlans => 'الحاسبة';

  @override
  String get plansNewPlan => 'خطة جديدة';

  @override
  String get plansItems => 'العناصر';

  @override
  String get plansEdit => 'تحرير الخطة';

  @override
  String get plansKindMeal => 'وجبة';

  @override
  String get plansGroupOther => 'أخرى';

  @override
  String get plansBadgeMeal => 'وجبة';

  @override
  String get plansBadgeDay => 'يوم';

  @override
  String get plansKindDay => 'يوم';

  @override
  String plansItemCount(Object count) {
    return '$count عناصر';
  }

  @override
  String get plansSetToday => 'تعيين لليوم';

  @override
  String get plansSetTodayDone =>
      'تم التعيين كتوصية اليوم — راجع الصفحة الرئيسية';

  @override
  String get plansSetTodayFailed => 'فشل التعيين لليوم';

  @override
  String get plansDeleteTitle => 'حذف الخطة';

  @override
  String get plansEmpty => 'لا توجد خطط بعد';

  @override
  String get plansPlanName => 'اسم الخطة';

  @override
  String get plansAddItem => 'إضافة عنصر';

  @override
  String get plansAddRecipe => 'إضافة وصفة';

  @override
  String get plansItemAdded => 'أُضيف — عدّل في القائمة';

  @override
  String get plansServings => 'الحصص';

  @override
  String get plansServingsPlus => 'حصة +1';

  @override
  String get plansQuantityMinus => 'تقليل الكمية';

  @override
  String get plansQuantityPlus => 'زيادة الكمية';

  @override
  String get plansQuantity => 'الكمية';

  @override
  String get plansTotals => 'الإجمالي مقابل الهدف';

  @override
  String get plansTotalCost => 'التكلفة';

  @override
  String get plansCalories => 'السعرات';

  @override
  String get plansProtein => 'البروتين';

  @override
  String get plansFat => 'الدهون';

  @override
  String get plansTarget => 'الهدف';

  @override
  String get plansCostTrend => 'اتجاه التكلفة';

  @override
  String get chartsLow => 'الأقل';

  @override
  String get chartsHigh => 'الأعلى';

  @override
  String get plansSaved => 'تم الحفظ';

  @override
  String get plansSaveFailed => 'فشل الحفظ';

  @override
  String get plansTypeRecipe => 'وصفة';

  @override
  String get plansTypeIngredient => 'مكوّن';

  @override
  String get plansTypeProduct => 'منتج';

  @override
  String get homeSwapAll => 'تبديل الكل';

  @override
  String get homeNotSet => 'غير محدد';

  @override
  String get homeBreakfast => 'الفطور';

  @override
  String get homeLunch => 'الغداء';

  @override
  String get homeDinner => 'العشاء';

  @override
  String get homeProtein => 'البروتين';

  @override
  String get homeCarbs => 'الكربوهيدرات';

  @override
  String get homeFat => 'الدهون';

  @override
  String get homeSwap => 'تبديل';

  @override
  String get homeConnectionTimeout =>
      'انتهت مهلة الاتصال. تحقق من الشبكة وحاول مجددًا.';

  @override
  String get homeConnectionFailed =>
      'فشل الاتصال بالشبكة. تحقق من الشبكة وحاول مجددًا.';

  @override
  String get homeServerBusy => 'الخادم مشغول. حاول مرة أخرى لاحقًا.';

  @override
  String get homeResourceNotFound => 'المورد المطلوب غير موجود.';

  @override
  String get homeLoadFailed => 'تعذّر تحميل التوصيات. حاول مرة أخرى لاحقًا.';

  @override
  String get homeGeneratingTimeout =>
      'لا تزال التوصيات قيد الإنشاء. حدّث الصفحة لاحقًا لعرضها.';

  @override
  String get homeSwapLimit => 'بدّلت هذه الوجبة مرات كثيرة اليوم. حاول غدًا.';

  @override
  String get homeSwapFailed => 'تعذّر تبديل الوجبة. حاول مرة أخرى لاحقًا.';

  @override
  String get homeSwapTimeout =>
      'انتهت مهلة تبديل الوجبة. حاول مرة أخرى لاحقًا.';

  @override
  String get homeSwapAllLimit => 'بدّلت كثيرًا اليوم. حاول غدًا.';

  @override
  String get homeRefreshFailed => 'تعذّر تحديث التوصيات. حاول مرة أخرى لاحقًا.';

  @override
  String get homeRefreshTimeout =>
      'انتهت مهلة تحديث التوصيات. حاول مرة أخرى لاحقًا.';

  @override
  String get recipeTitle => 'الوصفات';

  @override
  String get recipeDetailTitle => 'تفاصيل الوصفة';

  @override
  String get recipeAnalysisTitle => 'تحليل الوصفة';

  @override
  String get recipeAnalysisChip => 'تحليل';

  @override
  String get recipeSearch => 'ابحث عن الوصفات...';

  @override
  String get recipeCreateTooltip => 'إنشاء وصفة';

  @override
  String get recipeLoading => 'جارٍ تحميل الوصفات...';

  @override
  String get recipeEmptyTitle => 'لا توجد وصفات بعد';

  @override
  String get recipeEmptySubtitle =>
      'انقر على الزر في الركن السفلي الأيمن لإنشاء أول وصفة.';

  @override
  String get recipeCategory => 'التصنيف';

  @override
  String get recipeDifficulty => 'الصعوبة';

  @override
  String get recipeUsedIngredients => 'المكوّنات المستخدمة';

  @override
  String get recipeSearchIngredientsHint =>
      'ابحث عن المكوّنات (يمكن اختيار أكثر من واحد)';

  @override
  String get recipeSpecialConditions => 'شروط خاصة';

  @override
  String get recipeConditionUnpriced => 'يحتوي مكوّنات بلا أسعار مُصانة';

  @override
  String get recipeConditionUnnourished => 'يحتوي مكوّنات بلا بيانات تغذية';

  @override
  String recipeServingsCount(Object count) {
    return '$count حصة';
  }

  @override
  String recipeCostPerServings(Object amount, Object count) {
    return '$amount / $count حصة';
  }

  @override
  String recipeCostPerServing(Object amount) {
    return '$amount / حصة';
  }

  @override
  String recipeCaloriesPerServing(Object amount) {
    return '$amount سعرة / حصة';
  }

  @override
  String get recipeCategoryMeatDish => 'طبق باللحم';

  @override
  String get recipeCategoryVegetableDish => 'طبق نباتي';

  @override
  String get recipeCategorySeafood => 'مأكولات بحرية';

  @override
  String get recipeCategoryStaple => 'طبق أساسي';

  @override
  String get recipeCategorySoupPorridge => 'شوربة أو عصيدة';

  @override
  String get recipeCategoryBreakfast => 'فطور';

  @override
  String get recipeCategoryDessert => 'حلويات';

  @override
  String get recipeCategorySeasoning => 'توابل';

  @override
  String get recipeCategorySemiFinished => 'نصف مصنّع';

  @override
  String get recipeCategorySnack => 'وجبة خفيفة';

  @override
  String get recipeDifficultySimple => 'سهلة جدًا';

  @override
  String get recipeDifficultyEasy => 'سهلة';

  @override
  String get recipeDifficultyMedium => 'متوسطة';

  @override
  String get recipeDifficultyHard => 'صعبة';

  @override
  String get recipeDifficultyExpert => 'خبيرة';

  @override
  String get recipePublish => 'نشر الوصفة';

  @override
  String get recipeDelete => 'حذف الوصفة';

  @override
  String get recipePublishTitle => 'نشر الوصفة';

  @override
  String get recipePublishDescription =>
      'بعد النشر ستكون الوصفة متاحة للمستخدمين الآخرين. يحتاج المستخدمون العاديون إلى مراجعة المسؤول.';

  @override
  String get recipeConfirmPublish => 'تأكيد النشر';

  @override
  String get recipePublishPending =>
      'أُرسل طلب النشر وهو بانتظار مراجعة المسؤول.';

  @override
  String get recipePublished => 'تم نشر الوصفة';

  @override
  String get recipeDeleteConfirm => 'هل تريد حذف هذه الوصفة؟';

  @override
  String get recipeDeleted => 'تم حذف الوصفة';

  @override
  String get recipeUnpublished => 'غير منشورة';

  @override
  String get recipeBasicInfoTitle => 'المعلومات الأساسية';

  @override
  String get recipeEditBasicInfo => 'تعديل المعلومات';

  @override
  String get recipeCostEstimate => 'تقدير التكلفة';

  @override
  String get recipeNoCostData => 'لا توجد بيانات تكلفة';

  @override
  String get recipeIngredients => 'المكوّنات';

  @override
  String get recipeEditIngredients => 'تعديل المكوّنات';

  @override
  String get recipeNoIngredients => 'لا توجد مكوّنات';

  @override
  String get recipeOptional => 'اختياري';

  @override
  String get recipeCalculatedFromIngredientsCost =>
      'محسوب من تكاليف المكوّنات:';

  @override
  String recipePriceStaleTooltip(Object date) {
    return 'آخر تحديث للسعر في $date، مرّ أكثر من 30 يومًا';
  }

  @override
  String get recipeGotIt => 'فهمت';

  @override
  String recipeRecommendedQuantity(Object quantity, Object unit) {
    return 'الموصى به $quantity $unit';
  }

  @override
  String get recipeSteps => 'الخطوات';

  @override
  String get recipeEditSteps => 'تعديل الخطوات';

  @override
  String get recipeNoSteps => 'لا توجد خطوات';

  @override
  String recipeStepMinutes(Object count) {
    return '$count دقيقة';
  }

  @override
  String get recipeNutritionPerServing => 'التغذية لكل حصة';

  @override
  String get recipeTips => 'نصائح';

  @override
  String get recipeEditTips => 'تعديل النصائح';

  @override
  String get recipeNoTips => 'لا توجد نصائح';

  @override
  String get recipePreviousImage => 'الصورة السابقة';

  @override
  String get recipeNextImage => 'الصورة التالية';

  @override
  String get recipeCreateTitle => 'إنشاء وصفة';

  @override
  String get recipeEditTitle => 'تعديل الوصفة';

  @override
  String get recipeName => 'اسم الوصفة';

  @override
  String get recipeIntroduction => 'مقدمة';

  @override
  String get recipeServingsField => 'الحصص';

  @override
  String get recipeTotalTimeMinutes => 'الوقت الإجمالي (دقائق)';

  @override
  String get recipeResultIngredient => 'المكوّن الناتج';

  @override
  String get recipeImageManager => 'إدارة الصور';

  @override
  String get recipeUpload => 'رفع';

  @override
  String get recipeCoverHint => 'تُستخدم الصورة الأولى كغلاف.';

  @override
  String get recipeCover => 'الغلاف';

  @override
  String get recipeDeleteImage => 'حذف الصورة';

  @override
  String get recipeDragToReorder => 'اسحب لإعادة الترتيب';

  @override
  String get recipeUnitUnspecified => 'غير محدد';

  @override
  String get recipeIngredientField => 'المكوّن';

  @override
  String get recipeAddIngredient => 'إضافة مكوّن';

  @override
  String get recipeMoveUp => 'تحريك لأعلى';

  @override
  String get recipeMoveDown => 'تحريك لأسفل';

  @override
  String get recipeQuantityNumeric => 'كمية';

  @override
  String get recipeQuantityToTaste => 'حسب الرغبة';

  @override
  String get recipeQuantitySmall => 'كمية قليلة';

  @override
  String get recipeRecommendedAmount => 'الكمية الموصى بها';

  @override
  String get recipeMinimum => 'الأقل';

  @override
  String get recipeMaximum => 'الأقصى';

  @override
  String get recipeNote => 'ملاحظة';

  @override
  String recipeStepNumberLabel(Object index) {
    return 'الخطوة $index';
  }

  @override
  String get recipeStepContent => 'المحتوى';

  @override
  String get recipeStepDuration => 'المدة (دقائق)';

  @override
  String get recipeStepTips => 'نصيحة الخطوة';

  @override
  String get recipeAddStep => 'إضافة خطوة';

  @override
  String get recipeAddTip => 'إضافة نصيحة';

  @override
  String get recipeSaveChanges => 'حفظ التعديلات';

  @override
  String get recipeNoSectionChanges => 'لا توجد تغييرات في هذا القسم';

  @override
  String get recipeNameRequired => 'أدخل اسم الوصفة';

  @override
  String get recipeLoadFailedError => 'تعذّر تحميل الوصفة. حاول مجددًا.';

  @override
  String get recipeImagePickFailed => 'تعذّر اختيار الصورة. حاول مجددًا.';

  @override
  String get recipeImageUploaded => 'تم رفع الصورة وستُحفظ عند الحفظ.';

  @override
  String get recipeImageUploadFailed => 'تعذّر رفع الصورة. حاول مجددًا.';

  @override
  String recipeIngredientQuantityIncomplete(Object row) {
    return 'كمية المكوّن في الصف $row غير مكتملة: أدخل كمية موصى بها، أو كمية موصى بها مع نطاق، أو نطاقًا فقط.';
  }

  @override
  String recipeIngredientFallbackName(Object id) {
    return 'مكوّن #$id';
  }

  @override
  String get recipeSaveSuccess => 'تم الحفظ';

  @override
  String get recipeCostShare => 'توزيع تكلفة المكوّنات';

  @override
  String get recipeUnknownIngredient => 'مكوّن غير معروف';

  @override
  String get recipeOther => 'أخرى';

  @override
  String get recipeCostTrend => 'اتجاه التكلفة';

  @override
  String get recipeNoCostTrend => 'لا توجد بيانات اتجاه التكلفة';

  @override
  String get recipeNoStackedCostTrend => 'لا توجد بيانات اتجاه التكلفة';

  @override
  String get recipeWeek => 'أسبوع';

  @override
  String get recipeMonth => 'شهر';

  @override
  String get recipeQuarter => 'ربع سنة';

  @override
  String get recipeYear => 'سنة';

  @override
  String get recipeAll => 'الكل';

  @override
  String get recipeAverageLabel => 'المتوسط';

  @override
  String get recipeRangeLabel => 'النطاق';

  @override
  String get recipeTotalLabel => 'الإجمالي';

  @override
  String get recipeMerchantCostEstimate => 'تقديرات تكلفة التاجر';

  @override
  String get recipeNoMerchantPriceData => 'لا توجد بيانات أسعار التاجر';

  @override
  String get recipeBestValue => 'أفضل قيمة';

  @override
  String recipeCoveredCount(Object covered, Object total) {
    return 'تم تغطية $covered/$total من المكوّنات';
  }

  @override
  String recipeInStore(Object amount) {
    return 'في المتجر $amount';
  }

  @override
  String recipeExternal(Object amount) {
    return 'خارجي $amount';
  }

  @override
  String recipeMissingIngredients(Object ingredients) {
    return 'مكوّنات ناقصة: $ingredients';
  }

  @override
  String recipeMerchantFallbackName(Object id) {
    return 'تاجر #$id';
  }

  @override
  String get recipeMerchantPriceRecommendation => 'توصيات أسعار التاجر';

  @override
  String get recipeNoMerchantComparisonData => 'لا توجد بيانات مقارنة التاجر';

  @override
  String get recipeIngredientAndAmount => 'المكوّن / الكمية';

  @override
  String get recipeNutritionSources => 'مصادر التغذية';

  @override
  String get recipeNrvMetrics => 'عناصر أساسية / NRV';

  @override
  String get recipeAllNutrients => 'الكل';

  @override
  String get recipeDisplayRange => 'نطاق العرض';

  @override
  String get recipeSource => 'المصدر';

  @override
  String get recipeTags => 'الوسوم';

  @override
  String get recipeTotalTime => 'الوقت الإجمالي';

  @override
  String get recipeImages => 'الصور';

  @override
  String get recipeCalculatedFromIngredientsPrice =>
      'محسوب من أسعار المكوّنات:';

  @override
  String get nutritionNutrientCopper => 'النحاس';

  @override
  String get nutritionNutrientManganese => 'المنغنيز';

  @override
  String get nutritionNutrientSelenium => 'السيلينيوم';

  @override
  String get barcodeScannerTitle => 'مسح الرمز الشريطي';

  @override
  String get entityUnitsMaintain => 'الصيانة';

  @override
  String get entityUnitsNoCustomUnits => 'لا توجد وحدات مخصصة';

  @override
  String get entityUnitsUnmappedTitle =>
      'وحدات للتهيئة (من الوصفات، افتراضي 100 غرام)';

  @override
  String get entityUnitsSourceAuto => 'تلقائي';

  @override
  String get entityUnitsSourceManual => 'يدوي';

  @override
  String get entityUnitsDensityInfo => 'معلومات الكثافة';

  @override
  String get entityUnitsNoDensityData => 'لا توجد بيانات كثافة';

  @override
  String get placeKindHome => 'المنزل';

  @override
  String get placeKindWork => 'العمل';

  @override
  String get placeKindOther => 'أخرى';

  @override
  String get placeAdd => 'إضافة مكان';

  @override
  String get placeDeleteTitle => 'حذف المكان';

  @override
  String placeDeleteMessage(Object name) {
    return 'هل تريد حذف \"$name\"؟';
  }

  @override
  String get placeAdded => 'تمت إضافة المكان';

  @override
  String get placeSaved => 'تم حفظ المكان';

  @override
  String get placeEmptyTitle => 'لا توجد أماكن محفوظة';

  @override
  String get placeEmptySubtitle =>
      'اضغط + في الزاوية السفلية اليمنى لإضافة مكان (المنزل، العمل، إلخ.)';

  @override
  String get placeMoreActions => 'مزيد من الإجراءات';

  @override
  String get placeSetDefault => 'تعيين كافتراضي';

  @override
  String placeSubtitle(Object kind, String radius, Object coordinates) {
    return '$kind · النطاق $radius كم · $coordinates';
  }

  @override
  String get placeMapFeatureDisabled =>
      'ميزات الخريطة معطلة، لذا يتعذر إدارة الأماكن المحفوظة.';

  @override
  String get placeOperationFailedRetry => 'فشلت العملية. أعد المحاولة.';

  @override
  String get placeSelectOnMapRequired => 'اختر موقعًا على الخريطة';

  @override
  String get placeNameRequired => 'أدخل اسم المكان';

  @override
  String get userPlaceEditTitle => 'تعديل المكان';

  @override
  String get userPlaceNameLabel => 'الاسم (مثال: المنزل، العمل)';

  @override
  String get userPlaceTypeLabel => 'النوع';

  @override
  String get userPlaceRadiusLabel => 'نطاق عرض الخريطة (تكبير عند التركيز)';

  @override
  String get userPlaceAddressLabel => 'العنوان (اختياري)';

  @override
  String get userPlacePositionLabel => 'الموقع (انقر على الخريطة للاختيار)';

  @override
  String get nutritionGoalsDescription =>
      'اضبط أهداف التغذية اليومية لتوصيات الوجبات.';

  @override
  String nutritionGoalEnergyLabel(Object unit) {
    return 'السعرات اليومية ($unit)';
  }

  @override
  String get nutritionGoalProteinLabel => 'البروتين (غ)';

  @override
  String get nutritionGoalCarbLabel => 'الكربوهيدرات (غ)';

  @override
  String get nutritionGoalFatLabel => 'الدهون (غ)';

  @override
  String get nutritionGoalCalorieRange =>
      'يجب أن تكون السعرات اليومية بين 500 و5000 سعرة حرارية';

  @override
  String get nutritionGoalProteinRange =>
      'يجب أن يتراوح البروتين بين 10 و300 غرام';

  @override
  String get nutritionGoalCarbRange =>
      'يجب أن تتراوح الكربوهيدرات بين 50 و600 غرام';

  @override
  String get nutritionGoalFatRange => 'يجب أن تتراوح الدهون بين 10 و200 غرام';

  @override
  String get unitPreferencesDescription =>
      'حدد وحداتك الافتراضية؛ ستعرض الصفحات الكميات وفقًا لها عند العرض والإدخال.';

  @override
  String get unitPreferencesEnergyUnit => 'وحدة الطاقة';

  @override
  String get unitPreferencesMassUnit => 'وحدة الكتلة الافتراضية';

  @override
  String get unitPreferencesVolumeUnit => 'وحدة الحجم الافتراضية';

  @override
  String get unitPreferencesPriceUnit =>
      'وحدة التسعير الافتراضية (تشمل القطعة/العبوة/الزجاجة)';

  @override
  String get unitPreferencesKilocalories => 'سعرات حرارية (kcal)';

  @override
  String get unitPreferencesKilojoules => 'كيلوجول (kJ)';

  @override
  String get unitPreferencesMassHint => 'غرامات (غ)';

  @override
  String get unitPreferencesVolumeHint => 'ملليلترات (مل)';

  @override
  String get unitPreferencesPriceHint => 'قطعة';

  @override
  String get unitPreferencesNone => 'غير محدد';

  @override
  String unitPreferencesAbbreviation(Object abbreviation) {
    return '($abbreviation)';
  }

  @override
  String get unitPreferencesLoadFailed =>
      'تعذر تحميل قائمة الوحدات. أعد المحاولة.';

  @override
  String get proposalStatusApproved => 'ساري';

  @override
  String get proposalStatusRejected => 'مرفوض';

  @override
  String get proposalStatusPending => 'قيد المراجعة';

  @override
  String get proposalTypeIngredient => 'مكوّن';

  @override
  String get proposalTypeNutrition => 'تغذية';

  @override
  String get proposalTypeUnit => 'وحدة';

  @override
  String get proposalTypeMerchant => 'تاجر';

  @override
  String get proposalTypeMerchantMerge => 'دمج التجار';

  @override
  String get proposalTypeProduct => 'منتج';

  @override
  String get proposalTypeRecipe => 'وصفة';

  @override
  String get proposalTypeUsdaMatch => 'مطابقة USDA';

  @override
  String get proposalTypeUnknown => 'غير معروف';

  @override
  String get proposalActionCreate => 'إضافة';

  @override
  String get proposalActionUpdate => 'تعديل';

  @override
  String get proposalActionMerge => 'دمج';

  @override
  String get proposalActionPublish => 'نشر';

  @override
  String get proposalActionUnknown => 'غير معروف';

  @override
  String proposalDetailTitle(int id) {
    return 'الاقتراح #$id';
  }

  @override
  String proposalEntityId(Object id) {
    return 'معرّف الكيان: $id';
  }

  @override
  String get proposalReviewComment => 'ملاحظة المراجعة';

  @override
  String get proposalChanges => 'التغييرات';

  @override
  String get proposalNoDetails => 'لا توجد تفاصيل';

  @override
  String get proposalValueNone => 'لا يوجد';

  @override
  String get proposalEmptyTitle => 'لا توجد اقتراحات';

  @override
  String get proposalEmptySubtitle =>
      'ستظهر تعديلاتك على البيانات المشتركة هنا';

  @override
  String get commonConfirm => 'تأكيد';

  @override
  String get commonLoadFailedRetry => 'تعذّر التحميل، يرجى إعادة المحاولة.';

  @override
  String get productMergeIntoProduct => 'دمج في منتج مرتبط';

  @override
  String productMergeDialogPrompt(Object name) {
    return 'اختر المنتج الذي تريد دمج $name فيه:';
  }

  @override
  String get productMergeNoSiblings =>
      'لا توجد منتجات أخرى ضمن هذا المكوّن لدمجها.';

  @override
  String get productMergeSuccess => 'تم الدمج بنجاح';

  @override
  String get productMergeFailed => 'فشل الدمج';

  @override
  String get productMergeProposalSubmitted =>
      'تم إرسال اقتراح الدمج بانتظار مراجعة المدير';

  @override
  String get productSplitToIngredient => 'تحويل إلى مكوّن';

  @override
  String get productSplitSuccess => 'تم التقسيم بنجاح';

  @override
  String get productSplitFailed => 'فشل التقسيم';

  @override
  String get productSplitProposalSubmitted =>
      'تم إرسال اقتراح التقسيم بانتظار مراجعة المدير';

  @override
  String get productSpecifyNewIngredientName => 'حدد اسم المكوّن الجديد';

  @override
  String get productNewIngredientName => 'اسم المكوّن الجديد';

  @override
  String get productInputIngredientName => 'أدخل اسم المكوّن';

  @override
  String get localNewNameSuffix => ' (جديد)';

  @override
  String get productMyWeightOverride => 'تجاوز الوزن العام (يؤثر عليّ فقط)';

  @override
  String productMyWeightGlobalDefault(Object value) {
    return 'الافتراضي العام: $value (يُستخدم عند عدم التجاوز)';
  }

  @override
  String get ingredientMergeIntoOther => 'دمج في مكوّن آخر';

  @override
  String get ingredientMergeTitle => 'دمج المكوّن';

  @override
  String get ingredientMergeDescription =>
      'بعد الدمج تنتقل مراجع الوصفات وارتباطات المنتجات إلى المكوّن الهدف. لا يمكن التراجع!';

  @override
  String get ingredientMergeSearchHint => 'ابحث عن المكوّن الهدف';

  @override
  String get ingredientConfirmMerge => 'تأكيد الدمج';

  @override
  String ingredientMergeConfirmText(Object source, Object target) {
    return 'دمج \"$source\" في \"$target\"؟';
  }

  @override
  String get ingredientMergeSuccess => 'تم الدمج';

  @override
  String get ingredientMergeFailed => 'فشل الدمج';

  @override
  String get ingredientMergeProposalSubmitted =>
      'تم إرسال اقتراح الدمج بانتظار مراجعة المدير';

  @override
  String get ingredientDeleteIngredient => 'حذف المكوّن';

  @override
  String get ingredientConfirmDelete => 'تأكيد الحذف';

  @override
  String ingredientDeleteConfirmText(Object name) {
    return 'حذف المكوّن \"$name\"؟ لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String get ingredientDeleted => 'تم الحذف';

  @override
  String get ingredientDeleteFailed => 'فشل الحذف';

  @override
  String get ingredientDeleteProposalSubmitted =>
      'تم إرسال اقتراح الحذف بانتظار مراجعة المدير';

  @override
  String get blacklistTitle => 'القائمة السوداء للمكوّنات';

  @override
  String get blacklistQuickSelect => 'اختيار سريع';

  @override
  String get blacklistSubscribedGroups => 'المجموعات المشترك بها';

  @override
  String blacklistGroupTitle(Object name, Object count) {
    return '$name ($count مكوّنًا)';
  }

  @override
  String get blacklistManualAdd => 'إضافات يدوية';

  @override
  String get blacklistManualEmpty => 'لا توجد مكوّنات مضافة يدويًا';

  @override
  String get blacklistSearchLabel =>
      'ابحث عن مكوّن لإضافته إلى القائمة السوداء';

  @override
  String get blacklistSubscribed => 'تم الاشتراك في المجموعة';

  @override
  String get blacklistUnsubscribed => 'تم إلغاء الاشتراك';

  @override
  String blacklistAddFailed(Object message) {
    return 'تعذّرت الإضافة: $message';
  }

  @override
  String blacklistRemoveFailed(Object message) {
    return 'تعذّر الإزالة: $message';
  }

  @override
  String blacklistActionFailed(Object message) {
    return 'فشلت العملية: $message';
  }

  @override
  String get hierarchyFactorSection => 'معامل التحويل';

  @override
  String get hierarchyFactorDefaultHint => 'اتركه فارغًا للنسبة 1:1';

  @override
  String get hierarchyFactorParentQuantity => 'كمية الأب';

  @override
  String get hierarchyFactorParentUnit => 'وحدة الأب';

  @override
  String get hierarchyFactorChildQuantity => 'كمية الابن';

  @override
  String get hierarchyFactorChildUnit => 'وحدة الابن';

  @override
  String get hierarchyFactorPreview => 'معاينة المعادلة';

  @override
  String get hierarchyFactorIncomplete =>
      'يجب ملء جميع حقول معامل التحويل أو تركها فارغة جميعها';

  @override
  String ingredientActiveFallbackSummary(Object chain) {
    return 'لا يوجد سعر مباشر (أو انتهت صلاحيته)، جارٍ استخدام التحويل البديل: $chain';
  }

  @override
  String get entityLinksIngredientHint =>
      'للتحويل بين المكوّنات، يُفضَّل استخدام علاقات البديل/الاحتياط مع معامل تحويل (تُدار في صفحة العلاقات الهرمية)؛ الربط هنا مناسب لسلاسل تغليف المنتجات';

  @override
  String get compareTitle => 'مقارنة الأسعار';

  @override
  String get compareTabOverview => 'نظرة عامة';

  @override
  String get compareTabPrices => 'العناصر';

  @override
  String get compareRegions => 'المناطق';

  @override
  String get compareNeedTwoRegions => 'اختر منطقتين على الأقل للمقارنة';

  @override
  String get compareLowestIndex => 'الأدنى';

  @override
  String compareRecordCount(Object count) {
    return '$count سجل';
  }

  @override
  String compareEntityCount(Object count) {
    return '$count منتج';
  }

  @override
  String comparePriceIndexTitle(Object base) {
    return 'مؤشر الأسعار ($base = 100)';
  }

  @override
  String get comparePriceIndexCaption => 'مؤشر الأسعار';

  @override
  String compareBasketNote(Object count) {
    return 'سلة من $count منتج له أسعار في المنطقة المرجعية خلال سنة؛ يستخدم الاتجاه المنتجات المسجلة في كل المناطق المقارنة';
  }

  @override
  String get compareBasketTrendTitle => 'اتجاه سعر السلة';

  @override
  String get compareTrendUnit => 'يوان/جين';

  @override
  String get compareTrendUnitJin => 'جين (500 غ)';

  @override
  String get compareByRegion => 'حسب المنطقة';

  @override
  String compareRegionsSuffix(Object count) {
    return 'و $count مناطق';
  }

  @override
  String get compareEntityTypeIngredient => 'المواد';

  @override
  String get compareEntityTypeProduct => 'المنتجات';

  @override
  String get compareSelectEntities => 'إضافة عناصر';

  @override
  String get compareSearchEntityHint => 'ابحث بالاسم';

  @override
  String get compareNoEntity => 'لا توجد نتائج';

  @override
  String get compareMatrixTitle => 'مقارنة الأسعار حسب المنطقة';

  @override
  String get compareMatrixEntityCol => 'العنصر';

  @override
  String get compareNoMatrixData => 'اختر المناطق والعناصر للمقارنة';

  @override
  String get compareUnassignedNote => 'التجار بدون منطقة تُحتسب في كل منطقة';

  @override
  String compareStaleRecord(Object days) {
    return 'آخر سجل قبل $days يوم';
  }

  @override
  String get compareNoRegionData => 'لا توجد أسعار في هذه المناطق';

  @override
  String get compareUnknownRegion => 'منطقة غير معروفة';

  @override
  String get compareRegionPrices => 'الأسعار حسب المنطقة';

  @override
  String get compareSelectedCount => 'محدد';

  @override
  String get navCompare => 'مقارنة الأسعار';

  @override
  String get compareNoBasketData => 'لا توجد بيانات أسعار للسلة بعد';

  @override
  String get compareTabRecipes => 'الوصفات والخطط';

  @override
  String get compareRecipesSection => 'تكلفة الوصفات';

  @override
  String get compareSelectRecipes => 'إضافة وصفات';

  @override
  String get comparePlansSection => 'إجماليات الخطط';

  @override
  String get compareSelectPlans => 'إضافة خطط';

  @override
  String get compareDimensionCurrent => 'الحالي';

  @override
  String get compareTotalsByRegion => 'الإجماليات حسب المنطقة';

  @override
  String get compareRegionCol => 'المنطقة';

  @override
  String get compareMetricCost => 'التكلفة';

  @override
  String get compareMetricCalories => 'السعرات (kcal)';

  @override
  String get compareMetricProtein => 'البروتين (غ)';

  @override
  String get compareMetricFat => 'الدهون (غ)';

  @override
  String get compareTabHeatmap => 'الخريطة الحرارية';

  @override
  String get compareHeatmapModeItem => 'أسعار عنصر';

  @override
  String get compareHeatmapModeOverall => 'المستوى العام للأسعار';

  @override
  String get compareHeatmapPickEntity => 'اختر مادة أو منتجًا';

  @override
  String get compareHeatmapOverallNote =>
      'يُلوَّن كل تاجر حسب مؤشر سلة أسعاره (وسيط كل التجار = 100؛ أساس مختلف عن مؤشر النظرة العامة، لا يُقارن مباشرة)';

  @override
  String get compareHeatmapEmpty =>
      'لا توجد أسعار تجار بإحداثيات في المناطق المحددة';

  @override
  String get compareStaleHint => 'السعر قديم';

  @override
  String get compareSampleCountUnit => 'منتجات';

  @override
  String get compareAddScopeItem => 'إضافة نطاق مخصص';

  @override
  String get legalPrivacyPolicy => 'سياسة الخصوصية';

  @override
  String get legalTermsOfService => 'شروط الخدمة';

  @override
  String get legalAgreePrefix => 'قرأت وأوافق على';

  @override
  String get legalAgreeAnd => 'و';

  @override
  String get legalAgreeRequired =>
      'يرجى قراءة سياسة الخصوصية وشروط الخدمة والموافقة عليهما أولاً';

  @override
  String get legalDocLoadFailed => 'تعذر تحميل المستند، يرجى المحاولة مرة أخرى';

  @override
  String get deleteAccountTitle => 'حذف الحساب';

  @override
  String get deleteAccountWarning =>
      'سيؤدي حذف الحساب إلى إزالة الحساب وسجلات الأسعار والتجار والوصفات والخطط والمفضلة وإعدادات الذكاء الاصطناعي والصور من الخادم نهائيًا (يُحتفظ بالمحتوى العام الذي يشير إليه مستخدمون آخرون دون بيانات هوية). أدخل كلمة المرور للتأكيد.';

  @override
  String get deleteAccountPasswordLabel => 'كلمة المرور الحالية';

  @override
  String get deleteAccountPasswordRequired => 'أدخل كلمة المرور';

  @override
  String get deleteAccountConfirm => 'تأكيد الحذف';

  @override
  String get deleteAccountFailed => 'تعذر حذف الحساب، يرجى المحاولة لاحقًا';

  @override
  String get deleteAccountWrongPassword => 'كلمة المرور غير صحيحة';

  @override
  String get deleteAccountUnsupported =>
      'إصدار الخادم الحالي لا يدعم حذف الحساب من التطبيق. يرجى سؤال مسؤول الخادم عن الترقية والمحاولة مرة أخرى.';

  @override
  String get aboutTitle => 'حول';

  @override
  String get aboutVersion => 'الإصدار';

  @override
  String get aboutServer => 'الخادم';

  @override
  String get aboutContact => 'وسيلة الاتصال';

  @override
  String get aboutAiSection => 'خدمة الذكاء الاصطناعي';

  @override
  String get aboutMapSection => 'خدمة الخرائط';

  @override
  String get aboutModel => 'النموذج';

  @override
  String get aboutFilingNo => 'رقم التسجيل';

  @override
  String get aboutApprovalNo => 'رقم اعتماد الخريطة';

  @override
  String get aboutAiDisabled => 'توصيات الذكاء الاصطناعي معطلة على هذا الخادم';

  @override
  String get aboutMapDisabled => 'الخرائط معطلة على هذا الخادم';

  @override
  String get aboutLoadFailedHint =>
      'تعذر قراءة إعدادات الخادم؛ يتم عرض معلومات التطبيق فقط';

  @override
  String get aboutUpdatedAt => 'تحديث المستندات';

  @override
  String get aiNoticeTitle => 'حول توصيات الذكاء الاصطناعي';

  @override
  String get aiNoticeBody =>
      'قد تُنشأ توصيات اليوم بواسطة الذكاء الاصطناعي المهيأ على خادمك. تُرسل تفضيلاتك وأهدافك الغذائية وأسماء الوصفات إلى الخادم وتُعالج بواسطة خدمة النموذج التي يهيئها مسؤول الخادم؛ ويمكن تعطيل الذكاء الاصطناعي على الخادم. راجع قسم خدمة الذكاء الاصطناعي في صفحة حول للتفاصيل.';

  @override
  String get aiNoticeViewAbout => 'عرض تفاصيل خدمة الذكاء الاصطناعي';

  @override
  String get aiNoticeOk => 'حسنًا';

  @override
  String get aboutApprovalMissing =>
      'غير محدد (أضفه في «معلومات الامتثال» على الخادم)';

  @override
  String get mapApprovalPending => 'رقم الاعتماد غير متوفر';

  @override
  String get aboutMobileVersion => 'إصدار التطبيق';

  @override
  String get aboutServerVersion => 'إصدار الخادم';

  @override
  String get aboutProjectHomepage => 'الصفحة الرئيسية للمشروع';

  @override
  String get aboutAuthorHomepage => 'صفحة المؤلف';

  @override
  String get aboutCopyright => 'حقوق النشر';

  @override
  String get aboutLinkOpenFailed => 'تعذر فتح الرابط';

  @override
  String get aboutAppleMapName => 'خرائط Apple';

  @override
  String get aboutServerVersionMissing =>
      'غير مُبلَّغ (إصدار الخادم قديم، يرجى ترقيته)';

  @override
  String get productSpecGroup => 'مجموعة الأحجام';

  @override
  String get productSpecGroupNone => 'بدون مجموعة أحجام';

  @override
  String get productSpecGroupNew => 'مجموعة أحجام جديدة';

  @override
  String get productSpecGroupHint =>
      'يمكن للأحجام المختلفة مشاركة جدول التغذية';

  @override
  String get productSimilarTitle => 'منتجات مشابهة';

  @override
  String get productSimilarJoinGroup => 'الانضمام للمجموعة';

  @override
  String get productSimilarOpen => 'عرض';

  @override
  String get productSimilarAppendBarcode => 'إضافة الباركود';

  @override
  String get productSimilarMerge => 'دمج';

  @override
  String get productSimilarBarcodeAppended => 'تمت إضافة الباركود';

  @override
  String get productSpecGroupManage => 'مجموعات أحجام المنتجات';

  @override
  String get productSpecGroupCreate => 'مجموعة أحجام جديدة';

  @override
  String productSpecGroupCreateForHint(Object name) {
    return '«$name» ليس في مجموعة أحجام بعد. ستبدأ المجموعة الجديدة به كعضو.';
  }

  @override
  String get productSpecGroupName => 'اسم مجموعة الأحجام';

  @override
  String get productSpecGroupIngredient => 'المكوّن المرتبط';

  @override
  String get productSpecGroupEmpty => 'لا توجد مجموعات أحجام بعد';

  @override
  String productSpecGroupMemberCount(int count) {
    return '$count أحجام';
  }

  @override
  String get productSpecGroupEditNutrition => 'تعديل التغذية المشتركة';

  @override
  String get productSpecGroupDelete => 'حذف مجموعة الأحجام';

  @override
  String productSpecGroupDeleteConfirm(String name) {
    return 'هل تريد حذف مجموعة الأحجام \"$name\"؟';
  }

  @override
  String get productSpecGroupCreated => 'تم إنشاء مجموعة الأحجام';

  @override
  String get productSpecGroupDeleted => 'تم حذف مجموعة الأحجام';

  @override
  String get productSpecGroupNoComparablePrice => 'لا يمكن التحويل إلى kg/L';

  @override
  String get productSpecGroupPickProduct => 'اختر منتجاً (يُنسخ الاسم/التغذية)';

  @override
  String get productSpecGroupEdit => 'تعديل مجموعة الأحجام';

  @override
  String get productSpecGroupUpdated => 'تم تحديث مجموعة الأحجام';

  @override
  String productSpecAdopt(Object amount, Object unit) {
    return 'استخدام $amount $unit';
  }

  @override
  String get productSpecAmount => 'كمية المواصفة';

  @override
  String get productSpecUnit => 'وحدة المواصفة';

  @override
  String get productSpecUnitNone => 'بدون';

  @override
  String get productSpecHint =>
      'اختر وحدة العبوة (كيس/علبة/زجاجة…) يدويًا؛ الكمية × وحدة المواصفة (مثل 1 كيس = 1.2 كجم) → تُحفظ كوحدة مخصصة افتراضية؛ اتركها فارغة للسائب';

  @override
  String get productSpecPairRequired => 'يجب إدخال كمية المواصفة ووحدتها معاً';

  @override
  String priceJinAnnotation(Object value) {
    return ' (= $value جان)';
  }

  @override
  String get unitPrefMassJinAnnotation => 'إظهار الجين للكميات الكتلية';

  @override
  String get unitPrefMassJinAnnotationHint =>
      'تظهر الكميات الكتلية في السجلات بتحويل الجين عند نصف الجين بالضبط، مثل \"500 غ (= 1 جان)\". للعرض فقط.';

  @override
  String get productCreateVariants => 'إنشاء متغيرات المجموعة';

  @override
  String productCreateVariantsHint(Object name) {
    return 'سينشئ منتجات متغيرة في نفس مجموعة المواصفات لـ\"$name\" (فئة واحدة لكل سطر)';
  }

  @override
  String get productVariantsInputLabel => 'فئات المتغيرات';

  @override
  String get productVariantsInputPlaceholder => 'عادي\nعضوي\nمستوي بالصقيع';

  @override
  String get productCreateVariantsNote =>
      'الاسم = الأساس + الفئة + مواصفة الأصل؛ ينسخ المواصفة والمجموعة ويستثني الباركودات والأسماء البديلة';

  @override
  String productVariantsCreated(Object count) {
    return 'تم إنشاء $count منتج متغير';
  }

  @override
  String get productCreateVariantsFailed =>
      'فشل إنشاء المتغيرات، يُرجى إعادة المحاولة';

  @override
  String get productsAggregateByGroup => 'التجميع حسب مجموعة المواصفات';

  @override
  String productsGroupVariantsCount(Object count) {
    return '$count فئة في هذه الصفحة';
  }

  @override
  String get productSpecPackageUnit => 'وحدة العبوة';

  @override
  String get nutritionScanButton => 'التعرّف بالكاميرا';

  @override
  String get nutritionScanTakePhoto => 'التقاط صورة';

  @override
  String get nutritionScanPickImage => 'اختيار صورة';

  @override
  String get nutritionScanCropTitle => 'تحديد ملصق التغذية';

  @override
  String get nutritionScanRecognizing => 'جارٍ التعرّف…';

  @override
  String nutritionScanRemaining(int count) {
    return 'المتبقي اليوم: $count';
  }

  @override
  String get nutritionScanLimitReached =>
      'استُنفدت محاولات الذكاء الاصطناعي اليوم';

  @override
  String nutritionScanApplied(int count) {
    return 'تم التعرّف على $count عنصرًا غذائيًا، يرجى التحقق منها قبل الحفظ';
  }

  @override
  String nutritionScanProductNameApplied(Object name) {
    return 'تمت تعبئة الاسم من العبوة «$name»، يمكنك تعديله';
  }

  @override
  String get nutritionScanPickFailed => 'تعذّرت قراءة الصورة، جرّب صورة أخرى';

  @override
  String get nutritionScanFailed => 'فشل التعرّف، يرجى المحاولة لاحقًا';

  @override
  String get nutritionScanUnitMissing => 'غير مذكور';

  @override
  String get nutritionScanPrivacy =>
      'تُرسل الصورة إلى خدمة الذكاء الاصطناعي لهذا التعرّف فقط';

  @override
  String nutritionScanWarnValueUnreadable(Object name) {
    return 'تعذّرت قراءة قيمة «$name» ولم تُسجّل';
  }

  @override
  String nutritionScanWarnUnitUnknown(Object name, Object unit) {
    return 'تعذّرت قراءة وحدة «$name» ($unit) ولم تُسجّل';
  }

  @override
  String nutritionScanWarnDuplicate(Object name) {
    return '«$name» مذكور أكثر من مرة، تم الاحتفاظ بالأول فقط';
  }

  @override
  String nutritionScanWarnBound(Object name, Object bound, Object value) {
    return '«$name» مذكور بحد «$bound»، سُجّل بقيمة $value، يرجى التحقق';
  }

  @override
  String nutritionScanWarnUnreadable(Object name) {
    return 'لم يتم التعرف على «$name»، يرجى إضافته يدويًا';
  }

  @override
  String get nutritionScanWarnBasisFallback =>
      'تعذّرت قراءة أساس التغذية، تمت تعبئته «لكل 100 غ»، يرجى التحقق';
}
