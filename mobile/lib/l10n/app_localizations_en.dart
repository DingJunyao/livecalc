// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'LiveCalc - Living Cost Calculator';

  @override
  String get commonSave => 'Save';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get formExitUnsavedTitle => 'Discard unsaved changes?';

  @override
  String get formExitUnsavedBody =>
      'What you filled in has not been saved and will be lost if you exit.';

  @override
  String get formExitDiscard => 'Discard and exit';

  @override
  String get commonUserInitial => '?';

  @override
  String get appBrandShort => 'LiveCalc';

  @override
  String get appSigningIn => 'Signing in...';

  @override
  String get authServerUnavailable =>
      'Unable to connect to the server. Check that it is running, the address is correct, and your network is available, then try again.';

  @override
  String get authLoginTitle => 'Sign in';

  @override
  String get authLoginSubtitle => 'Enter your account details';

  @override
  String get authUsername => 'Username';

  @override
  String get authPassword => 'Password';

  @override
  String get authUsernameRequired => 'Enter a username';

  @override
  String get authPasswordRequired => 'Enter a password';

  @override
  String get authLoginButton => 'Sign in';

  @override
  String get authNoAccountRegister => 'No account? Create one';

  @override
  String get authServerNotConfigured => 'No server configured';

  @override
  String get authChangeServer => 'Change server';

  @override
  String get authRegisterTitle => 'Create account';

  @override
  String get authUsernameMinLength => 'Username must be at least 3 characters';

  @override
  String get authEmail => 'Email';

  @override
  String get authEmailRequired => 'Enter an email address';

  @override
  String get authEmailInvalid => 'Enter a valid email address';

  @override
  String get authPhoneOptional => 'Phone (optional)';

  @override
  String get authInviteCode => 'Invite code';

  @override
  String get authInviteCodeRequired => 'Enter an invite code';

  @override
  String get authConfigLoadFailed =>
      'Could not load registration settings. Check your network and try again.';

  @override
  String get authRegisterButton => 'Create account';

  @override
  String get authHaveAccountLogin => 'Already have an account? Sign in';

  @override
  String get authInviteCodeNowRequired =>
      'Registration failed: the server now requires an invite code';

  @override
  String get authServerConfigSubtitle => 'Living Cost Calculator';

  @override
  String get authServerAddress => 'Server address';

  @override
  String get authServerAddressHint => 'https://example.com';

  @override
  String get authServerAddressRequired => 'Enter a server address';

  @override
  String get authServerAddressHttpRequired =>
      'Must start with http:// or https://';

  @override
  String get authConnectionFailed => 'Connection failed:';

  @override
  String get authConnect => 'Connect';

  @override
  String get authCannotConnectServer =>
      'Could not connect to the server. Check the address or network and try again.';

  @override
  String get authLoginInvalidCredentials => 'Incorrect username or password';

  @override
  String get authLoginEndpointMissing =>
      'The login endpoint does not exist. Check the server version.';

  @override
  String get authServerError => 'Internal server error. Try again later.';

  @override
  String get authLoginNetworkError =>
      'Sign-in failed. Check your network and try again.';

  @override
  String get authLoginGenericError => 'Sign-in failed. Try again later.';

  @override
  String authRegisterFailedDetail(Object detail) {
    return 'Registration failed: $detail';
  }

  @override
  String get authRegisterInvalid =>
      'Registration failed. Check your registration details.';

  @override
  String get authRegisterEndpointMissing =>
      'The registration endpoint does not exist. Check the server version.';

  @override
  String get authRegisterServerError => 'Registration failed. Try again later.';

  @override
  String get authRegisterNetworkError =>
      'Registration failed. Check your network and try again.';

  @override
  String get authRegisterGenericError =>
      'Registration failed. Try again later.';

  @override
  String get authCropAvatar => 'Crop avatar';

  @override
  String get authAvatarUpdated => 'Avatar updated';

  @override
  String get authAvatarUploadFailed => 'Avatar upload failed. Try again.';

  @override
  String get authNoChangesToSave => 'No changes to save';

  @override
  String get authSaved => 'Saved';

  @override
  String get authSaveFailedRetry => 'Save failed. Try again.';

  @override
  String get authSaveFailedCheckInput =>
      'Save failed. Check your input and try again.';

  @override
  String get authEditAccountTitle => 'Edit account';

  @override
  String get authTapChangeAvatar => 'Tap to change avatar';

  @override
  String get authUsernameLabel => 'Username *';

  @override
  String get authUsernameLength => 'Username must be 3-50 characters';

  @override
  String get authNickname => 'Nickname';

  @override
  String get authNicknameMaxLength => 'Nickname cannot exceed 50 characters';

  @override
  String get authEditEmailInvalid => 'Enter a valid email address';

  @override
  String get authPhoneInvalid => 'Enter a valid phone number';

  @override
  String get authRegion => 'Region';

  @override
  String get authChangePasswordOptional => 'Change password (optional)';

  @override
  String get authCurrentPassword => 'Current password';

  @override
  String get authCurrentPasswordRequired =>
      'Provide your current password to change passwords';

  @override
  String get authNewPassword => 'New password (at least 6 characters)';

  @override
  String get authNewPasswordMinLength =>
      'New password must be at least 6 characters';

  @override
  String get authConfirmNewPassword => 'Confirm new password';

  @override
  String get authPasswordsDoNotMatch => 'The new passwords do not match';

  @override
  String get authSaving => 'Saving...';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileAnonymousUser => 'User';

  @override
  String get profileSettings => 'Settings';

  @override
  String get profileLanguage => 'Language';

  @override
  String get profileRegionalFormat => 'Regional format';

  @override
  String get profileStartupPage => 'Startup page';

  @override
  String get profileStartupPageHome => 'Recommendations';

  @override
  String get profileStartupPagePrices => 'Pricing';

  @override
  String get profileStartupPageRecipes => 'Recipes';

  @override
  String get profileDefaultCurrency => 'Default currency';

  @override
  String get profileFollowRegion => 'Follow your region';

  @override
  String get profileDefaultCalcScope => 'Default calculation scope';

  @override
  String get profileCalcScopeAll => 'All regions';

  @override
  String get profileCalcScopeCountry => 'Country/region';

  @override
  String get profileCalcScopeProvince => 'Province';

  @override
  String get profileCalcScopeCity => 'City';

  @override
  String get profileCalcScopeCounty => 'County';

  @override
  String get profileCustomCalcScopes => 'Custom calculation scopes';

  @override
  String get profileCustomCalcScopesSubtitle =>
      'Combine multiple regions for cost calculation';

  @override
  String get calcScopeListTitle => 'Custom calculation scopes';

  @override
  String get calcScopeAdd => 'New scope';

  @override
  String get calcScopeEdit => 'Edit scope';

  @override
  String get calcScopeNameLabel => 'Scope name';

  @override
  String get calcScopeNameHint => 'e.g. Around my hometown';

  @override
  String get calcScopeNameRequired => 'Please enter a scope name';

  @override
  String get calcScopeRegionsLabel => 'Selected regions (mixed levels allowed)';

  @override
  String get calcScopeAddRegion => 'Add selected region';

  @override
  String get calcScopeRegionAdded => 'Added';

  @override
  String get calcScopeNoRegion => 'No region selected yet';

  @override
  String get calcScopeEmptyTitle => 'No custom scopes yet';

  @override
  String get calcScopeEmptySubtitle => 'Tap the button below to create one';

  @override
  String get calcScopeDefaultBadge => 'Default';

  @override
  String get calcScopeSetDefault => 'Set as default calculation scope';

  @override
  String get calcScopeDeleteTitle => 'Delete custom scope';

  @override
  String calcScopeDeleteMessage(Object name) {
    return 'Delete \"$name\"? Defaults using this scope will fall back.';
  }

  @override
  String get calcScopeSaved => 'Saved';

  @override
  String get calcScopeDeleted => 'Deleted';

  @override
  String get calcScopeDefaultSet => 'Set as default calculation scope';

  @override
  String get calcScopeRegionRequired => 'Select at least one region';

  @override
  String get calcScopeMoreActions => 'More actions';

  @override
  String get calcScopeOperationFailed => 'Operation failed. Try again.';

  @override
  String get profileUnitPreferences => 'Unit preferences';

  @override
  String get profileNutritionGoals => 'Nutrition goals';

  @override
  String get profileSaveButtonPosition => 'Save button position';

  @override
  String get saveButtonPositionTop => 'Top right';

  @override
  String get saveButtonPositionBottom => 'Bottom of page';

  @override
  String get saveButtonPositionHint => 'Saved on this device only';

  @override
  String get saveButtonPositionDuoRailNote =>
      'If the side rail is shown, the save button always appears in the upper part of the rail, whichever option you choose.';

  @override
  String get profileMyData => 'My data';

  @override
  String get profileMyProposals => 'My proposals';

  @override
  String get profileMyPlaces => 'My places';

  @override
  String get profileLogout => 'Sign out';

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
  String get profileCurrencyNameCNY => 'Chinese yuan';

  @override
  String get profileCurrencyNameUSD => 'US dollar';

  @override
  String get profileCurrencyNameEUR => 'Euro';

  @override
  String get profileCurrencyNameGBP => 'British pound';

  @override
  String get profileCurrencyNameJPY => 'Japanese yen';

  @override
  String get profileCurrencyNameHKD => 'Hong Kong dollar';

  @override
  String get profileCurrencyNameKRW => 'South Korean won';

  @override
  String get profileCurrencyNameSGD => 'Singapore dollar';

  @override
  String get profileCurrencyNameAUD => 'Australian dollar';

  @override
  String get profileCurrencyNameCAD => 'Canadian dollar';

  @override
  String get profileCurrencyNameTWD => 'New Taiwan dollar';

  @override
  String get profileCurrencyNameTHB => 'Thai baht';

  @override
  String get profileCurrencyNameMYR => 'Malaysian ringgit';

  @override
  String get profileCurrencyNameVND => 'Vietnamese dong';

  @override
  String get profileCurrencyNameRUB => 'Russian ruble';

  @override
  String get profileCurrencyNameAED => 'UAE dirham';

  @override
  String get profileCurrencyNameBGN => 'Bulgarian lev';

  @override
  String get profileCurrencyNameBRL => 'Brazilian real';

  @override
  String get profileCurrencyNameCHF => 'Swiss franc';

  @override
  String get profileCurrencyNameCZK => 'Czech koruna';

  @override
  String get profileCurrencyNameDKK => 'Danish krone';

  @override
  String get profileCurrencyNameHUF => 'Hungarian forint';

  @override
  String get profileCurrencyNameIDR => 'Indonesian rupiah';

  @override
  String get profileCurrencyNameILS => 'Israeli new shekel';

  @override
  String get profileCurrencyNameINR => 'Indian rupee';

  @override
  String get profileCurrencyNameISK => 'Icelandic króna';

  @override
  String get profileCurrencyNameMXN => 'Mexican peso';

  @override
  String get profileCurrencyNameNOK => 'Norwegian krone';

  @override
  String get profileCurrencyNameNZD => 'New Zealand dollar';

  @override
  String get profileCurrencyNamePHP => 'Philippine peso';

  @override
  String get profileCurrencyNamePLN => 'Polish złoty';

  @override
  String get profileCurrencyNameRON => 'Romanian leu';

  @override
  String get profileCurrencyNameSEK => 'Swedish krona';

  @override
  String get profileCurrencyNameTRY => 'Turkish lira';

  @override
  String get profileCurrencyNameZAR => 'South African rand';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonLoading => 'Loading...';

  @override
  String get commonEmptyTitle => 'Nothing here yet';

  @override
  String get commonClose => 'Close';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonApply => 'Apply';

  @override
  String get commonApplying => 'Applying...';

  @override
  String get commonReset => 'Reset';

  @override
  String get commonDone => 'Done';

  @override
  String get commonSaveFailedRetry => 'Save failed. Try again.';

  @override
  String get commonSaving => 'Saving...';

  @override
  String get commonSubmittedPendingReview =>
      'Submitted. Pending administrator review.';

  @override
  String get commonListSeparator => ', ';

  @override
  String get navHome => 'Home';

  @override
  String get navPrices => 'Prices';

  @override
  String get navRecipes => 'Recipes';

  @override
  String get navIngredients => 'Ingredients';

  @override
  String get navProducts => 'Products';

  @override
  String get navMerchants => 'Merchants';

  @override
  String get navProfile => 'Profile';

  @override
  String get navMore => 'More';

  @override
  String get navFavorites => 'Favorites';

  @override
  String get shortcutRecordPrice => 'Record price';

  @override
  String get shortcutDailyRecommendation => 'Daily picks';

  @override
  String get shortcutRecipes => 'Recipes';

  @override
  String get aliasAddHelper => 'Press + to add';

  @override
  String get aliasAdd => 'Add';

  @override
  String get regionSelect => 'Select';

  @override
  String get regionCountry => 'Country/region';

  @override
  String get regionProvince => 'Province';

  @override
  String get regionCity => 'City';

  @override
  String get regionCounty => 'County';

  @override
  String get calcContextTooltip => 'Region / calculation scope / currency';

  @override
  String get calcContextTitle => 'Region / calculation scope / currency';

  @override
  String get calcAppliedForSession => 'Applied for this session';

  @override
  String get calcApplyFailed => 'Could not apply. Try again.';

  @override
  String get calcResetToPersonal => 'Reset to personal settings';

  @override
  String pendingModificationReview(Object modifications) {
    return 'Pending administrator review: edit $modifications';
  }

  @override
  String pendingDeletionReview(Object deletions) {
    return 'Pending administrator review: delete $deletions';
  }

  @override
  String pendingCombinedReview(Object modifications, Object deletions) {
    return 'Pending review: edit $modifications, delete $deletions';
  }

  @override
  String get merchantPricesTitle => 'Merchant prices';

  @override
  String get merchantLowest => 'Lowest';

  @override
  String get includeComputed => 'Include fallback';

  @override
  String get computedPrice => 'Fallback/derived price';

  @override
  String get computedSourceFallback => 'Fallback/substitute relation';

  @override
  String get computedSourceNameMatch => 'Same-name product match';

  @override
  String get computedSourceRecipe => 'Semi-finished recipe';

  @override
  String get computedSourceContains => 'Child-ingredient aggregation';

  @override
  String get originalDirectPrice => 'Previous direct price';

  @override
  String get chartOverall => 'Overall';

  @override
  String get chartByMerchant => 'By merchant';

  @override
  String get nutritionTitle => 'Nutrition';

  @override
  String nutritionPerBase(Object base) {
    return '(per $base)';
  }

  @override
  String get nutritionBasis => 'Per';

  @override
  String get nutritionBasisHint =>
      'Match the label; custom units are supported (e.g. 1 bag = 250 g)';

  @override
  String get nutritionNoData => 'No nutrition data';

  @override
  String get nutritionNoDataHint =>
      'Use Edit in the top-right corner to add it';

  @override
  String get nutritionNutrient => 'Nutrient';

  @override
  String get nutritionQuantity => 'Quantity';

  @override
  String get nutritionUnit => 'Unit';

  @override
  String get nutritionCollapse => 'Collapse';

  @override
  String nutritionExpand(String count) {
    return 'Show $count more';
  }

  @override
  String get nutritionNrvExplanation =>
      'NRV = percent of nutrient reference values';

  @override
  String get nutritionEditTitle => 'Edit nutrition';

  @override
  String get nutritionClearCustom => 'Clear custom nutrition';

  @override
  String get nutritionManualEdit => 'Manual edit';

  @override
  String get nutritionConfirmMatch => 'Confirm match';

  @override
  String get nutritionConfirmMatchDescription =>
      'This will replace the current nutrition data with the selected USDA food. This cannot be undone. Continue?';

  @override
  String get nutritionConfirmWrite => 'Confirm write';

  @override
  String get nutritionUsdaLoadFailed => 'Could not load USDA data';

  @override
  String get nutritionAtLeastOne => 'Enter at least one nutrient';

  @override
  String get nutritionBackToList => 'Back to list';

  @override
  String get nutritionSearchLabel => 'Search (original or translated text)';

  @override
  String get nutritionUsdaSearchPrompt => 'Enter keywords to search USDA foods';

  @override
  String nutritionUsdaResultDetail(
      Object description, Object dataType, String nutrientCount) {
    return '$description - $dataType - $nutrientCount nutrients';
  }

  @override
  String get nutritionAddNutrient => 'Add nutrient';

  @override
  String get nutritionNutrientEnergy => 'Energy';

  @override
  String get nutritionNutrientProtein => 'Protein';

  @override
  String get nutritionNutrientFat => 'Fat';

  @override
  String get nutritionNutrientCarbohydrate => 'Carbohydrates';

  @override
  String get nutritionNutrientDietaryFiber => 'Dietary fiber';

  @override
  String get nutritionNutrientSodium => 'Sodium';

  @override
  String get nutritionNutrientPotassium => 'Potassium';

  @override
  String get nutritionNutrientCalcium => 'Calcium';

  @override
  String get nutritionNutrientIron => 'Iron';

  @override
  String get nutritionNutrientZinc => 'Zinc';

  @override
  String get nutritionNutrientPhosphorus => 'Phosphorus';

  @override
  String get nutritionNutrientMagnesium => 'Magnesium';

  @override
  String get nutritionNutrientVitaminA => 'Vitamin A';

  @override
  String get nutritionNutrientVitaminC => 'Vitamin C';

  @override
  String get nutritionNutrientVitaminB1 => 'Vitamin B1';

  @override
  String get nutritionNutrientVitaminB2 => 'Vitamin B2';

  @override
  String get nutritionNutrientVitaminB6 => 'Vitamin B6';

  @override
  String get nutritionNutrientVitaminB12 => 'Vitamin B12';

  @override
  String get nutritionNutrientVitaminD => 'Vitamin D';

  @override
  String get nutritionNutrientVitaminE => 'Vitamin E';

  @override
  String get nutritionNutrientVitaminK => 'Vitamin K';

  @override
  String get nutritionNutrientFolate => 'Folate';

  @override
  String get nutritionNutrientNiacin => 'Niacin';

  @override
  String get nutritionNutrientCholesterol => 'Cholesterol';

  @override
  String get nutritionNutrientSaturatedFat => 'Saturated fat';

  @override
  String get nutritionNutrientSugar => 'Sugar';

  @override
  String nutritionFromProductsTooltip(int count) {
    return 'Not recorded on the ingredient — weighted average of $count product(s) nutrition below';
  }

  @override
  String get nutritionNutrientTransFat => 'Trans fat';

  @override
  String get nutritionNutrientMonounsaturatedFat => 'Monounsaturated fat';

  @override
  String get nutritionNutrientPolyunsaturatedFat => 'Polyunsaturated fat';

  @override
  String get entityLinksTitle => 'Links & conversion';

  @override
  String get entityLinksToSection => 'Linked to';

  @override
  String get entityLinksTargetType => 'Object type';

  @override
  String get entityLinksTargetPlaceholder => 'Choose product/ingredient';

  @override
  String get entityLinksUnitsEmpty =>
      'No units available. Add one in Units & densities first.';

  @override
  String get entityLinksConversionSection => 'Conversion';

  @override
  String get entityLinksSaveFailed => 'Save failed. Try again.';

  @override
  String get entityLinksSelectTargetFirst => 'Select a target first';

  @override
  String get entityLinksHint =>
      'Linking does not merge products/ingredients. Direct prices win; the link is only used when a price is missing. Example: 1 pack of 5 = 5 single packs; 3 kg fresh shiitake = 1 kg dried shiitake.';

  @override
  String get entityLinksAdd => 'Link';

  @override
  String get entityLinksAddTitle => 'Add link';

  @override
  String get entityLinksEmpty =>
      'No links yet. Tap “Link” to add a conversion, e.g. “1 pack of 5 = 5 single packs”.';

  @override
  String get entityLinksSaved => 'Link saved';

  @override
  String get entityLinksDelete => 'Delete link';

  @override
  String get entityLinksDeleteConfirm =>
      'Delete this link? It will no longer be used for conversion.';

  @override
  String get entityLinksDeleted => 'Link deleted';

  @override
  String get entityLinksPending => 'Pending';

  @override
  String get entityLinksEdit => 'Edit link';

  @override
  String entityLinksReadOnlyScope(Object name) {
    return 'Links of ingredient “$name” (read-only)';
  }

  @override
  String get entityLinksCurrent => 'Current';

  @override
  String get entityLinksProduct => 'Product';

  @override
  String get entityLinksIngredient => 'Ingredient';

  @override
  String get entityLinksSearch => 'Search products/ingredients';

  @override
  String get entityLinksQuantity => 'Quantity';

  @override
  String get entityLinksUnit => 'Unit';

  @override
  String get entityLinksPreview => 'Preview';

  @override
  String get entityLinksNote => 'Note (optional)';

  @override
  String get entityLinksNoPrice =>
      'No price on the other side; only the conversion is saved.';

  @override
  String entityLinksUnresolvable(Object unit, Object other) {
    return 'Cannot convert to grams: set a unit weight for “$unit” or “$other” first.';
  }

  @override
  String get entityLinksTargetRequired => 'Choose a product/ingredient to link';

  @override
  String get entityLinksQuantityInvalid =>
      'Both quantities must be greater than 0';

  @override
  String get entityLinksUnitRequired => 'Both units are required';

  @override
  String get unitsScreenTitle => 'Units & densities';

  @override
  String unitsScreenTitleWithName(Object name) {
    return '$name - Units & densities';
  }

  @override
  String get unitsCustomTab => 'Custom units';

  @override
  String get unitsDensityTab => 'Densities';

  @override
  String get unitsAddTitle => 'Add unit';

  @override
  String get unitsEditTitle => 'Edit unit';

  @override
  String get unitsNameRequired => 'Enter a unit name';

  @override
  String get unitsNameLabel => 'Unit name *';

  @override
  String get unitsConversionLabel => 'Conversion (1 unit = ? each)';

  @override
  String get unitsWeightLabel => 'Weight (g/each)';

  @override
  String get unitsSetDefault => 'Set as default unit';

  @override
  String get unitsSave => 'Save unit';

  @override
  String get unitsUnmappedTitle => 'Units to configure (default 100 g)';

  @override
  String unitsUnmappedUsage(Object unit, String count) {
    return '$unit ($count uses)';
  }

  @override
  String unitsConversionDetail(Object unit, Object factor) {
    return '1 $unit = $factor each';
  }

  @override
  String unitsWeightDetail(Object weight) {
    return '$weight g / each';
  }

  @override
  String get unitsVolumeLabel => 'Volume per unit (mL)';

  @override
  String unitsVolumeDetail(Object volume, Object grams) {
    return '$volume mL (≈$grams g)';
  }

  @override
  String unitsVolumeDensityHint(Object density, Object grams) {
    return '≈$grams g at current density $density g/mL; falls back to water density when unset';
  }

  @override
  String get unitsVolumeDensityHintEmpty =>
      'Enter the volume per unit to see the converted weight';

  @override
  String get unitsWeightValueLabel => 'Amount';

  @override
  String get unitsWeightUnitLabel => 'Unit';

  @override
  String get unitsWeightUnitDefault => 'Default (g)';

  @override
  String unitsCustomUnitInherited(Object name) {
    return '$name (from ingredient)';
  }

  @override
  String unitsCustomUnitOption(Object name) {
    return '$name (custom unit)';
  }

  @override
  String unitsQuantityChain(Object unit, Object amount, Object weightUnit) {
    return '1 $unit = $amount $weightUnit';
  }

  @override
  String unitsQuantityVolumeChain(
      Object unit, Object amount, Object weightUnit, Object grams) {
    return '1 $unit = $amount $weightUnit (≈ $grams g)';
  }

  @override
  String get unitsSelfReference => 'A custom unit cannot reference itself';

  @override
  String get unitsReferenceMissing =>
      'The referenced custom unit does not exist';

  @override
  String get unitsDensityPresets => 'Common liquid densities (kg/m³)';

  @override
  String get unitsPresetWater => 'Water';

  @override
  String get unitsPresetMilk => 'Milk';

  @override
  String get unitsPresetCookingOil => 'Cooking oil';

  @override
  String get unitsPresetSoySauce => 'Soy sauce';

  @override
  String get unitsPresetHoney => 'Honey';

  @override
  String get unitsDefault => 'Default';

  @override
  String get unitsPendingReview => 'Pending';

  @override
  String get unitsDeleteTitle => 'Delete unit';

  @override
  String unitsDeleteMessage(Object unit) {
    return 'Delete \"$unit\"?';
  }

  @override
  String get unitsDensityRequired => 'Enter a valid density';

  @override
  String get densityAddTitle => 'Add density';

  @override
  String get densityLabel => 'Density (kg/m³) *';

  @override
  String get densityConditionLabel =>
      'Condition (for example: diced / crushed, optional)';

  @override
  String get densitySave => 'Save density';

  @override
  String get densityDeleteTitle => 'Delete density';

  @override
  String get densityDeleteMessage => 'Delete this density record?';

  @override
  String get priceEditTitle => 'Edit price record';

  @override
  String get priceRecordTitle => 'Record price';

  @override
  String get priceMerchantLabel => 'Merchant';

  @override
  String get priceProductLabel => 'Product';

  @override
  String get priceProductRequired => 'Choose a product';

  @override
  String get priceLabel => 'Price';

  @override
  String get priceCurrencyLabel => 'Currency';

  @override
  String get priceQuantityLabel => 'Quantity';

  @override
  String get priceUnitLabel => 'Unit';

  @override
  String get priceIncludeInSpending => 'Include in spending';

  @override
  String get priceIncludeInSpendingDescription =>
      'This price record came from an actual purchase and will be used in spending calculations';

  @override
  String get priceRecordedAt => 'Recorded at';

  @override
  String get priceNotesLabel => 'Notes';

  @override
  String get priceNotesHint => 'Notes (optional)';

  @override
  String get priceValidRequired => 'Enter a valid price';

  @override
  String get priceQuantityRequired => 'Enter a valid quantity';

  @override
  String get priceSearchHint => 'Search products...';

  @override
  String get priceMoreActions => 'More actions';

  @override
  String priceDeleteRecordMessage(Object name, Object price) {
    return 'Delete the price record for \"$name\" ($price)?';
  }

  @override
  String get priceListEmptySubtitle =>
      'Tap the button in the lower-right corner to record the first price';

  @override
  String get priceFilterTitle => 'Filter options';

  @override
  String get priceFilterAllMerchants => 'All merchants';

  @override
  String get priceFilterRecordType => 'Record type';

  @override
  String get priceRecordTypePurchase => 'Purchase';

  @override
  String get priceRecordTypePrice => 'Comparison';

  @override
  String get priceFilterDateRange => 'Date range';

  @override
  String get priceFilterStart => 'Start';

  @override
  String get priceFilterEnd => 'End';

  @override
  String get priceAddRecordTitle => 'Add price record';

  @override
  String get priceProductNameLabel => 'Product name';

  @override
  String get priceProductNameHint => 'Search or enter a new product name';

  @override
  String get priceScanProductTooltip => 'Scan product';

  @override
  String get priceBarcodeNotFoundTitle => 'Local product not found';

  @override
  String get priceNameLabel => 'Name';

  @override
  String get priceBarcodeLookupFailed => 'Barcode lookup failed. Try again.';

  @override
  String get priceBarcodeSearching => 'Looking up product info...';

  @override
  String priceNoProductFoundCreate(String name) {
    return 'No match for \"$name\" — tap to create a product';
  }

  @override
  String get quickFillTitle => 'Quick fill';

  @override
  String get quickFillSelectMerchant => 'Select merchant';

  @override
  String get quickFillMerchantSearchHint => 'Search or select a merchant';

  @override
  String get quickFillNoHistoryProducts => 'No historical products yet';

  @override
  String get quickFillNewProduct => 'New product';

  @override
  String get quickFillProductHeader => 'Product';

  @override
  String get quickFillUnitPriceHeader => 'Unit price';

  @override
  String get quickFillSaveAll => 'Save all prices';

  @override
  String quickFillSavedCount(Object count) {
    return 'Saved $count records';
  }

  @override
  String get pricePasteImportTooltip => 'Paste import';

  @override
  String get pricePasteImportTitle => 'Paste price import';

  @override
  String get priceCopyTemplate => 'Copy template';

  @override
  String get priceTemplateCopied => 'Template copied';

  @override
  String get pricePasteTextLabel =>
      'Paste price text\n(one per line, format: name price[/unit])';

  @override
  String get pricePasteHint =>
      'Celery 1.88\nMushrooms 4/bag\nTofu 5.18/kg\nPotato starch 2.5/200g';

  @override
  String get priceParseAndMatch => 'Parse and match';

  @override
  String pricePasteSummary(Object matched, Object unmatched, Object invalid) {
    return 'Matched $matched · Pending $unmatched · Unrecognized $invalid';
  }

  @override
  String pricePasteImporting(Object current, Object total) {
    return 'Importing $current/$total...';
  }

  @override
  String pricePasteImportAll(Object count) {
    return 'Import all ($count records)';
  }

  @override
  String pricePasteImportComplete(Object success, Object fail) {
    return 'Import complete: $success succeeded, $fail failed';
  }

  @override
  String pricePasteFailures(Object items) {
    return 'Failed: $items';
  }

  @override
  String get pricePasteErrorEmptyLine => 'Empty line';

  @override
  String get pricePasteErrorCommentLine => 'Comment line';

  @override
  String get pricePasteErrorUnrecognized => 'Unrecognized format';

  @override
  String get pricePasteErrorEmptyName => 'Product name is empty';

  @override
  String get pricePasteErrorInvalidPrice => 'Invalid price';

  @override
  String pricePasteInvalidLine(Object error) {
    return '($error)';
  }

  @override
  String pricePasteInvalidNamedLine(Object name, Object error) {
    return '$name ($error)';
  }

  @override
  String get pricePasteLinkExisting => 'Link an existing product';

  @override
  String get pricePasteLinkIngredient => 'Link to ingredient';

  @override
  String get pricePasteSearchIngredients => 'Search ingredients...';

  @override
  String get pricePasteCreateSameIngredientProduct =>
      'Create same-named ingredient + product';

  @override
  String get ingredientCategoryGrains => 'Grains';

  @override
  String get ingredientCategoryVegetables => 'Vegetables';

  @override
  String get ingredientCategoryFruits => 'Fruits';

  @override
  String get ingredientCategoryMeat => 'Meat';

  @override
  String get ingredientCategorySeafood => 'Seafood';

  @override
  String get ingredientCategoryEggs => 'Eggs';

  @override
  String get ingredientCategoryDairy => 'Dairy';

  @override
  String get ingredientCategorySoy => 'Soy';

  @override
  String get ingredientCategorySeasoning => 'Seasoning';

  @override
  String get ingredientCategoryOil => 'Oil';

  @override
  String get ingredientCategoryNuts => 'Nuts';

  @override
  String get ingredientCategoryBeverages => 'Beverages';

  @override
  String get ingredientCategoryOthers => 'Others';

  @override
  String get journeyFilters => 'Filters';

  @override
  String get journeyConfirm => 'Confirm';

  @override
  String get journeyClear => 'Clear';

  @override
  String get journeyRefresh => 'Refresh';

  @override
  String get journeyRecordPrice => 'Record price';

  @override
  String get journeyLoadMore => 'Load more';

  @override
  String get journeyUnknownMerchant => 'Unknown merchant';

  @override
  String get journeyBasicInformation => 'Basic information';

  @override
  String get journeyLatestPrice => 'Latest price';

  @override
  String get journeyNoPriceData => 'No price data';

  @override
  String get journeyPriceRecords => 'Price records';

  @override
  String get journeyAddRecord => 'Add record';

  @override
  String get journeyNoPriceRecords => 'No price records';

  @override
  String get journeyCreatedAt => 'Created at';

  @override
  String get journeyUpdated => 'Updated';

  @override
  String get journeyUpdateFailed => 'Update failed. Try again.';

  @override
  String get journeyDeleted => 'Deleted';

  @override
  String get journeyDeleteFailed => 'Delete failed. Try again.';

  @override
  String get journeyDeleteRecordTitle => 'Delete record';

  @override
  String journeyDeleteRecordMessage(Object name) {
    return 'Delete the price record for \"$name\"?';
  }

  @override
  String get journeyDeleteThisRecordMessage => 'Delete this price record?';

  @override
  String get journeyDeleteProductTitle => 'Delete product';

  @override
  String journeyDeleteProductMessage(Object name) {
    return 'Delete product \"$name\"?';
  }

  @override
  String get journeyDeleteProposalSubmitted =>
      'Delete proposal submitted and awaiting administrator review';

  @override
  String get journeyProductDeleted => 'Product deleted';

  @override
  String get journeyPendingNutrition => 'Nutrition';

  @override
  String get journeyPendingCustomUnits => 'Custom units';

  @override
  String get journeyPendingDensity => 'Density';

  @override
  String get journeyPendingHierarchy => 'Hierarchy';

  @override
  String get journeyBasicInfoSaved => 'Basic information saved';

  @override
  String get journeyEditSubmitted =>
      'Edit submitted and awaiting administrator review';

  @override
  String get journeyRelatedProducts => 'Related products';

  @override
  String get journeyNoRelatedProducts => 'No related products';

  @override
  String get journeyRelatedRecipes => 'Related recipes';

  @override
  String get journeyNoRelatedRecipes => 'No related recipes';

  @override
  String journeyUsage(Object usage) {
    return 'Usage $usage';
  }

  @override
  String journeyServings(String count) {
    return '$count servings';
  }

  @override
  String get journeyNoHierarchy => 'No hierarchy';

  @override
  String journeyRelationStrength(String value) {
    return 'Strength: $value';
  }

  @override
  String get journeyAdjustStrength => 'Adjust strength';

  @override
  String get ingredientDetailTitle => 'Ingredient details';

  @override
  String get ingredientPendingName => 'Name';

  @override
  String get ingredientPendingCategory => 'Category';

  @override
  String get ingredientPendingAliases => 'Aliases';

  @override
  String get ingredientTitle => 'Ingredients';

  @override
  String get ingredientChip => 'Ingredient';

  @override
  String get productChip => 'Product';

  @override
  String get ingredientSearch => 'Search ingredients...';

  @override
  String get ingredientEmptyTitle => 'No ingredients';

  @override
  String get ingredientEmptySubtitle =>
      'Tap the button in the lower-right corner to add the first ingredient';

  @override
  String get ingredientNoLinkedProducts =>
      'This ingredient has no linked product. Add a product first.';

  @override
  String get ingredientPriceRecorded => 'Price recorded';

  @override
  String get ingredientRecordPriceFailed =>
      'Could not record the price. Try again.';

  @override
  String get ingredientCategory => 'Category';

  @override
  String get ingredientNoCategories => 'No categories';

  @override
  String get ingredientSpecialConditions => 'Special conditions';

  @override
  String get ingredientConditionNoPrice => 'No maintained price';

  @override
  String get ingredientConditionNoRecentPrice =>
      'No product priced in the last month';

  @override
  String get productConditionNoRecentPrice => 'No price in the last month';

  @override
  String get ingredientConditionNoNutrition => 'No nutrition data configured';

  @override
  String get ingredientConditionSinglePrice => 'Only one price record';

  @override
  String get ingredientConditionSingleMerchant =>
      'Only one merchant has prices';

  @override
  String get ingredientConditionNoRecipe => 'No related recipe';

  @override
  String get ingredientConditionNoProduct => 'No child product';

  @override
  String get ingredientMakingSource => 'Made from';

  @override
  String ingredientMadeFrom(Object name) {
    return 'Made from \"$name\"';
  }

  @override
  String get ingredientAddTitle => 'Add ingredient';

  @override
  String get ingredientEditTitle => 'Edit ingredient';

  @override
  String get ingredientName => 'Ingredient name';

  @override
  String get ingredientAliases => 'Aliases';

  @override
  String get ingredientUncategorized => 'Uncategorized';

  @override
  String get ingredientCategoriesLoading => 'Loading categories...';

  @override
  String get ingredientCategoriesLoadFailed => 'Could not load categories';

  @override
  String get ingredientLoadFailed =>
      'Could not load the ingredient. Try again.';

  @override
  String get ingredientNameRequired => 'Ingredient name is required';

  @override
  String get ingredientCreated => 'Ingredient created';

  @override
  String get ingredientManageRelations => 'Manage relations';

  @override
  String get ingredientRelationGraph => 'Relation graph';

  @override
  String get ingredientRelationList => 'Relation list';

  @override
  String get ingredientDeleteRelation => 'Delete relation';

  @override
  String get ingredientDeleteRelationMessage =>
      'Delete this hierarchy relation?';

  @override
  String get ingredientSelectRelation => 'Select an ingredient';

  @override
  String get ingredientAddRelation => 'Add hierarchy relation';

  @override
  String get ingredientAdjustRelationStrength => 'Adjust relation strength';

  @override
  String get ingredientChangeToAddRelation => 'Change to add relation';

  @override
  String get ingredientSearchRelation => 'Search ingredient *';

  @override
  String get ingredientRelationType => 'Relation type';

  @override
  String get ingredientSaveRelation => 'Save relation';

  @override
  String get ingredientRelationContains => 'Contains';

  @override
  String get ingredientRelationSubstitutable => 'Substitute';

  @override
  String get ingredientRelationFallback => 'Fallback';

  @override
  String ingredientRelationFallbackName(int id) {
    return 'Ingredient #$id';
  }

  @override
  String get productTitle => 'Products';

  @override
  String get productSearch => 'Search products...';

  @override
  String get productEmptyTitle => 'No products';

  @override
  String get productEmptySubtitle =>
      'Tap the button in the lower-right corner to add the first product';

  @override
  String get productNoBrand => 'No brand';

  @override
  String get productPriceRecorded => 'Price recorded';

  @override
  String get productLinkedIngredient => 'Linked ingredient';

  @override
  String get productIngredientCategory => 'Ingredient category';

  @override
  String get productBrand => 'Brand';

  @override
  String get productSpecialConditions => 'Special conditions';

  @override
  String get productAllIngredients => 'All ingredients';

  @override
  String get productAllBrands => 'All brands';

  @override
  String get productEditBasicInfo => 'Edit basic information';

  @override
  String get productAddTitle => 'Add product';

  @override
  String get productEditTitle => 'Edit product';

  @override
  String get productName => 'Product name *';

  @override
  String get productSearchIngredient =>
      'Search and select a linked ingredient *';

  @override
  String get productCreateSameName => 'Add corresponding ingredient';

  @override
  String get productCreateSameNameHint =>
      'Fill in the ingredient name, category and aliases below; leave the name empty to use the product name.';

  @override
  String get productNewIngredientNameHint =>
      'Leave empty to use the product name';

  @override
  String get productBarcode => 'Barcode';

  @override
  String get productScanBarcode => 'Scan barcode';

  @override
  String get productBarcodeNotFound =>
      'No product info found for this barcode; fill it in manually.';

  @override
  String productBarcodeExists(String name) {
    return 'This barcode already belongs to \"$name\", no need to create it again.';
  }

  @override
  String get productTags => 'Tags';

  @override
  String get productLookupLoading => 'Looking up product information...';

  @override
  String get productLoadFailed => 'Could not load the product. Try again.';

  @override
  String get productNameRequired => 'Product name is required';

  @override
  String get productSelectIngredientOrCreate =>
      'Select a linked ingredient or enable \"Add corresponding ingredient\".';

  @override
  String get productCreateIngredientFailed => 'Failed to create ingredient';

  @override
  String get productCreated => 'Product created';

  @override
  String get productDraftUnitsButton => 'Custom units';

  @override
  String productDraftUnitsButtonCount(int count) {
    return 'Custom units ($count)';
  }

  @override
  String get productDraftNutritionButton => 'Nutrition';

  @override
  String productDraftNutritionButtonCount(int count) {
    return 'Nutrition ($count)';
  }

  @override
  String productDraftSavedTogether(Object target) {
    return 'Fill in here; everything is saved together when you save the $target';
  }

  @override
  String get productDraftTargetProduct => 'product';

  @override
  String get productDraftTargetIngredient => 'ingredient';

  @override
  String productDraftExtrasSaved(Object target, int units, int nutrients) {
    return '$target saved with $units custom unit(s) and $nutrients nutrient(s)';
  }

  @override
  String productDraftExtrasPending(Object target) {
    return '$target saved; custom units/nutrition were submitted for review';
  }

  @override
  String productDraftUnitCycle(Object names) {
    return 'Custom units contain a circular reference and were not saved: $names';
  }

  @override
  String productDraftUnitRefMissing(Object names) {
    return 'Referenced custom unit was not saved (possibly pending review); skipped: $names';
  }

  @override
  String productDraftUnitFailed(Object name, Object detail) {
    return 'Failed to save custom unit \"$name\": $detail';
  }

  @override
  String productDraftNutritionFailed(Object detail) {
    return 'Failed to save nutrition: $detail';
  }

  @override
  String productDanglingUnitsRetargeted(Object names) {
    return 'These custom units referenced units missing from the new ingredient and now point to the same-named unit: $names';
  }

  @override
  String productDanglingUnitsRemoved(Object names) {
    return 'Removed custom unit(s) referencing units missing from the new ingredient: $names';
  }

  @override
  String productDanglingUnitsRemovePending(Object names) {
    return 'Submitted removal of custom unit(s) referencing units missing from the new ingredient (pending review): $names';
  }

  @override
  String get productDetailTitle => 'Product details';

  @override
  String get productPendingName => 'Name';

  @override
  String get productPendingBrand => 'Brand';

  @override
  String get productPendingBarcode => 'Barcode';

  @override
  String get productPendingLinkedIngredient => 'Linked ingredient';

  @override
  String get productPendingAliases => 'Aliases';

  @override
  String get productPendingTags => 'Tags';

  @override
  String get merchantTitle => 'Merchants';

  @override
  String get merchantDetailTitle => 'Merchant details';

  @override
  String get merchantAddTitle => 'Add merchant';

  @override
  String get merchantEditTitle => 'Edit merchant';

  @override
  String get merchantCreateButton => 'Create';

  @override
  String get merchantSaved => 'Merchant saved';

  @override
  String get merchantCreated => 'Merchant created';

  @override
  String merchantSaveFailed(Object error) {
    return 'Save failed: $error';
  }

  @override
  String get merchantSearch => 'Search merchants...';

  @override
  String get merchantNoAddress => 'No address';

  @override
  String get merchantUnnamed => 'Unnamed merchant';

  @override
  String get merchantShowMap => 'Show map';

  @override
  String get merchantHideMap => 'Hide map';

  @override
  String get merchantShowClosed => 'Show closed merchants';

  @override
  String get merchantShowOtherRegions => 'Show merchants from other regions';

  @override
  String get merchantShowOtherRegionsHint =>
      'Includes all regions, unaffected by calculation scope';

  @override
  String get favoritesAdd => 'Favorite';

  @override
  String get favoritesRemove => 'Remove favorite';

  @override
  String get favoritesRemoved => 'Removed from favorites';

  @override
  String get favoritesAddFailed => 'Failed to favorite';

  @override
  String get favoritesRemoveFailed => 'Failed to remove favorite';

  @override
  String get favoritesOnlyFilter => 'Only my favorites';

  @override
  String get favoritesEmpty => 'No favorites yet';

  @override
  String get favoritesTabIngredients => 'Ingredients';

  @override
  String get favoritesTabProducts => 'Products';

  @override
  String get favoritesTabRecipes => 'Recipes';

  @override
  String get favoritesTabMerchants => 'Merchants';

  @override
  String get merchantFavoritesOnly => 'Favorites only';

  @override
  String get merchantNoMaintainedPrice => 'No maintained price';

  @override
  String get merchantFilterTitle => 'Filter options';

  @override
  String get merchantDeleteTitle => 'Delete merchant';

  @override
  String merchantDeleteMessage(Object name) {
    return 'Delete merchant \"$name\"?';
  }

  @override
  String get merchantDeleted => 'Merchant deleted';

  @override
  String get merchantFavorite => 'Add to favorites';

  @override
  String get merchantRemoveFavorite => 'Remove from favorites';

  @override
  String get merchantLocateOnMap => 'Locate on map';

  @override
  String get merchantNoLocationSet => 'No location set';

  @override
  String get merchantLocation => 'Location';

  @override
  String get merchantLocationPickerTitle =>
      'Location (tap the map to choose, optional)';

  @override
  String get merchantIsOpen => 'Open';

  @override
  String get merchantOpen => 'Open';

  @override
  String get merchantClosed => 'Closed';

  @override
  String get merchantStatus => 'Business status';

  @override
  String get merchantNoFavoriteMerchants => 'No favorite merchants';

  @override
  String get merchantNoFavoriteMerchantsHint =>
      'Favorite merchants will appear here';

  @override
  String get merchantNoMerchants => 'No merchants';

  @override
  String get merchantNoMerchantsHint =>
      'Tap the button in the lower-right corner to add the first merchant';

  @override
  String get merchantName => 'Name';

  @override
  String get merchantNameOptional => 'Merchant name (optional)';

  @override
  String get merchantAddress => 'Address';

  @override
  String get appleMapsMatches => 'Apple Maps matches';

  @override
  String get merchantDefaultCurrency => 'Default currency';

  @override
  String get merchantCurrencyFollowRegion => 'Follow region';

  @override
  String get merchantProductPrices => 'Product prices';

  @override
  String get merchantNoProductPrices =>
      'This merchant has no product prices yet';

  @override
  String get mapLayerSwitch => 'Switch map style';

  @override
  String get mapLayerStandard => 'Standard';

  @override
  String get mapLayerSatellite => 'Satellite';

  @override
  String get mapLayerAmap => 'AMap';

  @override
  String get mapLayerTencent => 'Tencent';

  @override
  String get mapLayerOsm => 'OSM';

  @override
  String get mapAllMerchants => 'All merchants';

  @override
  String get mapChooseSavedPlace => 'Choose a saved place';

  @override
  String get mapClearLocation => 'Clear location';

  @override
  String get mapLocateCurrentLocation => 'Locate current location';

  @override
  String get mapLocateAndChoose => 'Locate and choose current location';

  @override
  String get mapNoMerchantLocations => 'No merchant locations';

  @override
  String get mapNoMerchantLocationsHint =>
      'Merchants without coordinates cannot be shown on the map';

  @override
  String get mapLatitude => 'Latitude';

  @override
  String get mapLongitude => 'Longitude';

  @override
  String get mapTapToPickLocation => 'Tap the map to choose a location';

  @override
  String get mapLocationServiceDisabled =>
      'Location services are off. Turn them on in system settings.';

  @override
  String get mapLocationPermissionDenied => 'Location permission denied';

  @override
  String get mapLocationPermissionDeniedForever =>
      'Location permission is permanently denied. Enable it in system settings.';

  @override
  String get mapLocationTimeout => 'Location timed out. Try again.';

  @override
  String get mapLocationFailed => 'Could not locate. Try again.';

  @override
  String get mapMerchantClosedSuffix => ' (closed)';

  @override
  String get commonGotIt => 'Got it';

  @override
  String get homeTodayTitle => 'Today\'s recommendations';

  @override
  String get homeGenerating => 'Generating today\'s recommendations…';

  @override
  String get homeEmpty =>
      'No recommendations yet. Tap refresh to generate today\'s recommendations.';

  @override
  String get mealsAiGenerated => 'AI generated';

  @override
  String get mealsChangeMeal => 'Change meal';

  @override
  String get mealsChangeDish => 'Swap dish';

  @override
  String get mealsRoleStaple => 'Staple';

  @override
  String get mealsRoleMain => 'Main';

  @override
  String get mealsRoleSide => 'Side';

  @override
  String get mealsRoleSoup => 'Soup';

  @override
  String get mealsRoleDrink => 'Drink';

  @override
  String get mealsPreferenceChip => 'Preference: ';

  @override
  String get mealsPreferencePlaceholder =>
      'One-line preference (e.g. something light)';

  @override
  String get mealsApplyPreference => 'Apply';

  @override
  String get mealsPreferenceTargetCurrent => 'Current meal';

  @override
  String get mealsPreferenceTargetAll => 'All three meals';

  @override
  String get mealsPreferenceApplied => 'Recomposed with your preference';

  @override
  String get mealsEstimatedToday => 'Estimated today';

  @override
  String get chartsAverage => 'Average';

  @override
  String get chartsRange => 'Range';

  @override
  String get plansDays => 'd';

  @override
  String get navPlans => 'Planner';

  @override
  String get plansNewPlan => 'New plan';

  @override
  String get plansItems => 'Items';

  @override
  String get plansEdit => 'Edit plan';

  @override
  String get plansKindMeal => 'Meal';

  @override
  String get plansGroupOther => 'Other';

  @override
  String get plansBadgeMeal => 'Meal';

  @override
  String get plansBadgeDay => 'Day';

  @override
  String get plansKindDay => 'Day';

  @override
  String plansItemCount(Object count) {
    return '$count items';
  }

  @override
  String get plansSetToday => 'Set as today';

  @override
  String get plansSetTodayDone => 'Set as today\'s recommendation — check Home';

  @override
  String get plansSetTodayFailed => 'Failed to set as today';

  @override
  String get plansDeleteTitle => 'Delete plan';

  @override
  String get plansEmpty => 'No plans yet';

  @override
  String get plansPlanName => 'Plan name';

  @override
  String get plansAddItem => 'Add item';

  @override
  String get plansAddRecipe => 'Add recipe';

  @override
  String get plansItemAdded => 'Added — adjust in the list';

  @override
  String get plansServings => 'Servings';

  @override
  String get plansServingsPlus => 'Servings +1';

  @override
  String get plansQuantityMinus => 'Decrease quantity';

  @override
  String get plansQuantityPlus => 'Increase quantity';

  @override
  String get plansQuantity => 'Quantity';

  @override
  String get plansTotals => 'Totals vs targets';

  @override
  String get plansTotalCost => 'Cost';

  @override
  String get plansCalories => 'Calories';

  @override
  String get plansProtein => 'Protein';

  @override
  String get plansFat => 'Fat';

  @override
  String get plansTarget => 'Target';

  @override
  String get plansCostTrend => 'Cost trend';

  @override
  String get chartsLow => 'Low';

  @override
  String get chartsHigh => 'High';

  @override
  String get plansSaved => 'Saved';

  @override
  String get plansSaveFailed => 'Failed to save';

  @override
  String get plansTypeRecipe => 'Recipe';

  @override
  String get plansTypeIngredient => 'Ingredient';

  @override
  String get plansTypeProduct => 'Product';

  @override
  String get homeSwapAll => 'Swap all';

  @override
  String get homeNotSet => 'Not set';

  @override
  String get homeBreakfast => 'Breakfast';

  @override
  String get homeLunch => 'Lunch';

  @override
  String get homeDinner => 'Dinner';

  @override
  String get homeProtein => 'Protein';

  @override
  String get homeCarbs => 'Carbs';

  @override
  String get homeFat => 'Fat';

  @override
  String get homeSwap => 'Swap';

  @override
  String get homeConnectionTimeout =>
      'Network timed out. Check your connection and try again.';

  @override
  String get homeConnectionFailed =>
      'Network connection failed. Check your connection and try again.';

  @override
  String get homeServerBusy => 'Server is busy. Try again later.';

  @override
  String get homeResourceNotFound => 'The requested resource was not found.';

  @override
  String get homeLoadFailed =>
      'Could not load recommendations. Try again later.';

  @override
  String get homeGeneratingTimeout =>
      'Recommendations are still generating. Refresh later to view them.';

  @override
  String get homeSwapLimit =>
      'You have swapped this meal too many times today. Try again tomorrow.';

  @override
  String get homeSwapFailed => 'Could not swap the meal. Try again later.';

  @override
  String get homeSwapTimeout => 'Swapping the meal timed out. Try again later.';

  @override
  String get homeSwapAllLimit =>
      'You have swapped too many times today. Try again tomorrow.';

  @override
  String get homeRefreshFailed =>
      'Could not refresh recommendations. Try again later.';

  @override
  String get homeRefreshTimeout =>
      'Refreshing recommendations timed out. Try again later.';

  @override
  String get recipeTitle => 'Recipes';

  @override
  String get recipeDetailTitle => 'Recipe details';

  @override
  String get recipeAnalysisTitle => 'Recipe analysis';

  @override
  String get recipeAnalysisChip => 'Analysis';

  @override
  String get recipeSearch => 'Search recipes...';

  @override
  String get recipeCreateTooltip => 'Create recipe';

  @override
  String get recipeLoading => 'Loading recipes...';

  @override
  String get recipeEmptyTitle => 'No recipes yet';

  @override
  String get recipeEmptySubtitle =>
      'Tap the button in the lower-right corner to create the first recipe.';

  @override
  String get recipeCategory => 'Category';

  @override
  String get recipeDifficulty => 'Difficulty';

  @override
  String get recipeUsedIngredients => 'Ingredients used';

  @override
  String get recipeSearchIngredientsHint =>
      'Search ingredients (select multiple)';

  @override
  String get recipeSpecialConditions => 'Special conditions';

  @override
  String get recipeConditionUnpriced =>
      'Has ingredients without maintained prices';

  @override
  String get recipeConditionUnnourished =>
      'Has ingredients without nutrition data';

  @override
  String recipeServingsCount(Object count) {
    return '$count servings';
  }

  @override
  String recipeCostPerServings(Object amount, Object count) {
    return '$amount / $count servings';
  }

  @override
  String recipeCostPerServing(Object amount) {
    return '$amount / serving';
  }

  @override
  String recipeCaloriesPerServing(Object amount) {
    return '$amount kcal / serving';
  }

  @override
  String get recipeCategoryMeatDish => 'Meat dish';

  @override
  String get recipeCategoryVegetableDish => 'Vegetable dish';

  @override
  String get recipeCategorySeafood => 'Seafood';

  @override
  String get recipeCategoryStaple => 'Staple food';

  @override
  String get recipeCategorySoupPorridge => 'Soup or porridge';

  @override
  String get recipeCategoryBreakfast => 'Breakfast';

  @override
  String get recipeCategoryDessert => 'Dessert';

  @override
  String get recipeCategorySeasoning => 'Seasoning';

  @override
  String get recipeCategorySemiFinished => 'Semi-finished';

  @override
  String get recipeCategorySnack => 'Snack';

  @override
  String get recipeDifficultySimple => 'Very easy';

  @override
  String get recipeDifficultyEasy => 'Easy';

  @override
  String get recipeDifficultyMedium => 'Medium';

  @override
  String get recipeDifficultyHard => 'Hard';

  @override
  String get recipeDifficultyExpert => 'Expert';

  @override
  String get recipePublish => 'Publish recipe';

  @override
  String get recipeDelete => 'Delete recipe';

  @override
  String get recipePublishTitle => 'Publish recipe';

  @override
  String get recipePublishDescription =>
      'After publishing, this recipe will be visible to other users. Standard users must wait for administrator review.';

  @override
  String get recipeConfirmPublish => 'Confirm publish';

  @override
  String get recipePublishPending =>
      'Publish submitted. Pending administrator review.';

  @override
  String get recipePublished => 'Recipe published';

  @override
  String get recipeDeleteConfirm => 'Delete this recipe?';

  @override
  String get recipeDeleted => 'Recipe deleted';

  @override
  String get recipeUnpublished => 'Unpublished';

  @override
  String get recipeBasicInfoTitle => 'Basic information';

  @override
  String get recipeEditBasicInfo => 'Edit basic info';

  @override
  String get recipeCostEstimate => 'Cost estimate';

  @override
  String get recipeNoCostData => 'No cost data';

  @override
  String get recipeIngredients => 'Ingredients';

  @override
  String get recipeEditIngredients => 'Edit ingredients';

  @override
  String get recipeNoIngredients => 'No ingredients';

  @override
  String get recipeOptional => 'Optional';

  @override
  String get recipeCalculatedFromIngredientsCost =>
      'Calculated from ingredient costs:';

  @override
  String recipePriceStaleTooltip(Object date) {
    return 'Price last updated on $date, over 30 days ago';
  }

  @override
  String get recipeGotIt => 'Got it';

  @override
  String recipeRecommendedQuantity(Object quantity, Object unit) {
    return 'Recommended $quantity $unit';
  }

  @override
  String get recipeSteps => 'Steps';

  @override
  String get recipeEditSteps => 'Edit steps';

  @override
  String get recipeNoSteps => 'No steps';

  @override
  String recipeStepMinutes(Object count) {
    return '$count min';
  }

  @override
  String get recipeNutritionPerServing => 'Nutrition (per serving)';

  @override
  String get recipeTips => 'Tips';

  @override
  String get recipeEditTips => 'Edit tips';

  @override
  String get recipeNoTips => 'No tips';

  @override
  String get recipePreviousImage => 'Previous image';

  @override
  String get recipeNextImage => 'Next image';

  @override
  String get recipeCreateTitle => 'Create recipe';

  @override
  String get recipeEditTitle => 'Edit recipe';

  @override
  String get recipeName => 'Recipe name';

  @override
  String get recipeIntroduction => 'Introduction';

  @override
  String get recipeServingsField => 'Servings';

  @override
  String get recipeTotalTimeMinutes => 'Total time (minutes)';

  @override
  String get recipeResultIngredient => 'Result ingredient';

  @override
  String get recipeImageManager => 'Image management';

  @override
  String get recipeUpload => 'Upload';

  @override
  String get recipeCoverHint => 'The first image is the cover.';

  @override
  String get recipeCover => 'Cover';

  @override
  String get recipeDeleteImage => 'Delete image';

  @override
  String get recipeDragToReorder => 'Drag to reorder';

  @override
  String get recipeUnitUnspecified => 'Not specified';

  @override
  String get recipeIngredientField => 'Ingredient';

  @override
  String get recipeAddIngredient => 'Add ingredient';

  @override
  String get recipeMoveUp => 'Move up';

  @override
  String get recipeMoveDown => 'Move down';

  @override
  String get recipeQuantityNumeric => 'Amount';

  @override
  String get recipeQuantityToTaste => 'To taste';

  @override
  String get recipeQuantitySmall => 'A little';

  @override
  String get recipeRecommendedAmount => 'Recommended amount';

  @override
  String get recipeMinimum => 'Minimum';

  @override
  String get recipeMaximum => 'Maximum';

  @override
  String get recipeNote => 'Note';

  @override
  String recipeStepNumberLabel(Object index) {
    return 'Step $index';
  }

  @override
  String get recipeStepContent => 'Content';

  @override
  String get recipeStepDuration => 'Duration (minutes)';

  @override
  String get recipeStepTips => 'Step tips';

  @override
  String get recipeAddStep => 'Add step';

  @override
  String get recipeAddTip => 'Add tip';

  @override
  String get recipeSaveChanges => 'Save changes';

  @override
  String get recipeNoSectionChanges => 'This section has no changes';

  @override
  String get recipeNameRequired => 'Enter a recipe name';

  @override
  String get recipeLoadFailedError => 'Could not load the recipe. Try again.';

  @override
  String get recipeImagePickFailed => 'Could not select an image. Try again.';

  @override
  String get recipeImageUploaded =>
      'Image uploaded. It will take effect after saving.';

  @override
  String get recipeImageUploadFailed =>
      'Could not upload the image. Try again.';

  @override
  String recipeIngredientQuantityIncomplete(Object row) {
    return 'Ingredient row $row has an incomplete quantity: enter a recommended amount, a recommended amount plus a range, or a range only.';
  }

  @override
  String recipeIngredientFallbackName(Object id) {
    return 'Ingredient #$id';
  }

  @override
  String get recipeSaveSuccess => 'Saved';

  @override
  String get recipeCostShare => 'Ingredient cost share';

  @override
  String get recipeUnknownIngredient => 'Unknown ingredient';

  @override
  String get recipeOther => 'Other';

  @override
  String get recipeCostTrend => 'Cost trend';

  @override
  String get recipeNoCostTrend => 'No cost trend data';

  @override
  String get recipeNoStackedCostTrend => 'No cost trend data';

  @override
  String get recipeWeek => 'Week';

  @override
  String get recipeMonth => 'Month';

  @override
  String get recipeQuarter => 'Quarter';

  @override
  String get recipeYear => 'Year';

  @override
  String get recipeAll => 'All';

  @override
  String get recipeAverageLabel => 'Average';

  @override
  String get recipeRangeLabel => 'Range';

  @override
  String get recipeTotalLabel => 'Total';

  @override
  String get recipeMerchantCostEstimate => 'Merchant cost estimates';

  @override
  String get recipeNoMerchantPriceData => 'No merchant price data';

  @override
  String get recipeBestValue => 'Best value';

  @override
  String recipeCoveredCount(Object covered, Object total) {
    return '$covered/$total ingredients covered';
  }

  @override
  String recipeInStore(Object amount) {
    return 'In store $amount';
  }

  @override
  String recipeExternal(Object amount) {
    return 'External $amount';
  }

  @override
  String recipeMissingIngredients(Object ingredients) {
    return 'Missing ingredients: $ingredients';
  }

  @override
  String recipeMerchantFallbackName(Object id) {
    return 'Merchant #$id';
  }

  @override
  String get recipeMerchantPriceRecommendation =>
      'Merchant price recommendations';

  @override
  String get recipeNoMerchantComparisonData => 'No merchant comparison data';

  @override
  String get recipeIngredientAndAmount => 'Ingredient / amount';

  @override
  String get recipeNutritionSources => 'Nutrition sources';

  @override
  String get recipeNrvMetrics => 'NRV metrics';

  @override
  String get recipeAllNutrients => 'All';

  @override
  String get recipeDisplayRange => 'Show scope';

  @override
  String get recipeSource => 'Source';

  @override
  String get recipeTags => 'Tags';

  @override
  String get recipeTotalTime => 'Total time';

  @override
  String get recipeImages => 'Images';

  @override
  String get recipeCalculatedFromIngredientsPrice =>
      'Calculated from ingredient prices:';

  @override
  String get nutritionNutrientCopper => 'Copper';

  @override
  String get nutritionNutrientManganese => 'Manganese';

  @override
  String get nutritionNutrientSelenium => 'Selenium';

  @override
  String get barcodeScannerTitle => 'Scan barcode';

  @override
  String get entityUnitsMaintain => 'Maintain';

  @override
  String get entityUnitsNoCustomUnits => 'No custom units';

  @override
  String get entityUnitsUnmappedTitle =>
      'Units to configure (from recipes, default 100 g)';

  @override
  String get entityUnitsSourceAuto => 'Auto';

  @override
  String get entityUnitsSourceManual => 'Manual';

  @override
  String get entityUnitsDensityInfo => 'Density information';

  @override
  String get entityUnitsNoDensityData => 'No density data';

  @override
  String get placeKindHome => 'Home';

  @override
  String get placeKindWork => 'Work';

  @override
  String get placeKindOther => 'Other';

  @override
  String get placeAdd => 'Add place';

  @override
  String get placeDeleteTitle => 'Delete place';

  @override
  String placeDeleteMessage(Object name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get placeAdded => 'Place added';

  @override
  String get placeSaved => 'Place saved';

  @override
  String get placeEmptyTitle => 'No saved places';

  @override
  String get placeEmptySubtitle =>
      'Tap + in the lower-right corner to add one (Home, Work, etc.)';

  @override
  String get placeMoreActions => 'More actions';

  @override
  String get placeSetDefault => 'Set as default';

  @override
  String placeSubtitle(Object kind, String radius, Object coordinates) {
    return '$kind · Range $radius km · $coordinates';
  }

  @override
  String get placeMapFeatureDisabled =>
      'Map features are disabled, so saved places cannot be maintained.';

  @override
  String get placeOperationFailedRetry => 'Operation failed. Try again.';

  @override
  String get placeSelectOnMapRequired => 'Select a location on the map';

  @override
  String get placeNameRequired => 'Enter a place name';

  @override
  String get userPlaceEditTitle => 'Edit place';

  @override
  String get userPlaceNameLabel => 'Name (for example: Home, Work)';

  @override
  String get userPlaceTypeLabel => 'Type';

  @override
  String get userPlaceRadiusLabel => 'Map view range (zoom when focused)';

  @override
  String get userPlaceAddressLabel => 'Address (optional)';

  @override
  String get userPlacePositionLabel => 'Location (tap the map to choose)';

  @override
  String get nutritionGoalsDescription =>
      'Set daily nutrition goals for meal recommendations.';

  @override
  String nutritionGoalEnergyLabel(Object unit) {
    return 'Daily calories ($unit)';
  }

  @override
  String get nutritionGoalProteinLabel => 'Protein (g)';

  @override
  String get nutritionGoalCarbLabel => 'Carbs (g)';

  @override
  String get nutritionGoalFatLabel => 'Fat (g)';

  @override
  String get nutritionGoalCalorieRange =>
      'Daily calories must be between 500 and 5000 kcal';

  @override
  String get nutritionGoalProteinRange =>
      'Protein must be between 10 and 300 g';

  @override
  String get nutritionGoalCarbRange => 'Carbs must be between 50 and 600 g';

  @override
  String get nutritionGoalFatRange => 'Fat must be between 10 and 200 g';

  @override
  String get unitPreferencesDescription =>
      'Set your default units; every page will display and fill amounts with them.';

  @override
  String get unitPreferencesEnergyUnit => 'Energy unit';

  @override
  String get unitPreferencesMassUnit => 'Default mass unit';

  @override
  String get unitPreferencesVolumeUnit => 'Default volume unit';

  @override
  String get unitPreferencesPriceUnit =>
      'Default pricing unit (including each / pack / bottle)';

  @override
  String get unitPreferencesKilocalories => 'Kilocalories (kcal)';

  @override
  String get unitPreferencesKilojoules => 'Kilojoules (kJ)';

  @override
  String get unitPreferencesMassHint => 'Grams (g)';

  @override
  String get unitPreferencesVolumeHint => 'Milliliters (ml)';

  @override
  String get unitPreferencesPriceHint => 'Each';

  @override
  String get unitPreferencesNone => 'Not set';

  @override
  String unitPreferencesAbbreviation(Object abbreviation) {
    return '($abbreviation)';
  }

  @override
  String get unitPreferencesLoadFailed =>
      'Could not load the unit list. Try again.';

  @override
  String get proposalStatusApproved => 'Applied';

  @override
  String get proposalStatusRejected => 'Rejected';

  @override
  String get proposalStatusPending => 'Pending';

  @override
  String get proposalTypeIngredient => 'Ingredient';

  @override
  String get proposalTypeNutrition => 'Nutrition';

  @override
  String get proposalTypeUnit => 'Unit';

  @override
  String get proposalTypeMerchant => 'Merchant';

  @override
  String get proposalTypeMerchantMerge => 'Merchant merge';

  @override
  String get proposalTypeProduct => 'Product';

  @override
  String get proposalTypeRecipe => 'Recipe';

  @override
  String get proposalTypeUsdaMatch => 'USDA match';

  @override
  String get proposalTypeUnknown => 'Unknown';

  @override
  String get proposalActionCreate => 'New';

  @override
  String get proposalActionUpdate => 'Modified';

  @override
  String get proposalActionMerge => 'Merge';

  @override
  String get proposalActionPublish => 'Publish';

  @override
  String get proposalActionUnknown => 'Unknown';

  @override
  String proposalDetailTitle(int id) {
    return 'Proposal #$id';
  }

  @override
  String proposalEntityId(Object id) {
    return 'Entity ID: $id';
  }

  @override
  String get proposalReviewComment => 'Review comment';

  @override
  String get proposalChanges => 'Changes';

  @override
  String get proposalNoDetails => 'No details';

  @override
  String get proposalValueNone => 'None';

  @override
  String get proposalEmptyTitle => 'No proposals';

  @override
  String get proposalEmptySubtitle =>
      'Your edits to shared data will appear here';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonLoadFailedRetry => 'Failed to load. Please retry.';

  @override
  String get productMergeIntoProduct => 'Merge into related product';

  @override
  String productMergeDialogPrompt(Object name) {
    return 'Choose which product to merge $name into:';
  }

  @override
  String get productMergeNoSiblings =>
      'There are no other products under this ingredient to merge.';

  @override
  String get productMergeSuccess => 'Merge succeeded';

  @override
  String get productMergeFailed => 'Merge failed';

  @override
  String get productMergeProposalSubmitted =>
      'Merge proposal submitted and awaiting admin review';

  @override
  String get productSplitToIngredient => 'Split into ingredient';

  @override
  String get productSplitSuccess => 'Split succeeded';

  @override
  String get productSplitFailed => 'Split failed';

  @override
  String get productSplitProposalSubmitted =>
      'Split proposal submitted and awaiting admin review';

  @override
  String get productSpecifyNewIngredientName => 'Name the new ingredient';

  @override
  String get productNewIngredientName => 'New ingredient name';

  @override
  String get productInputIngredientName => 'Enter an ingredient name';

  @override
  String get localNewNameSuffix => ' (new)';

  @override
  String get productMyWeightOverride =>
      'Override global weight (only affects me)';

  @override
  String productMyWeightGlobalDefault(Object value) {
    return 'Global default: $value (used when not overridden)';
  }

  @override
  String get ingredientMergeIntoOther => 'Merge into other ingredient';

  @override
  String get ingredientMergeTitle => 'Merge ingredient';

  @override
  String get ingredientMergeDescription =>
      'After merging, recipe references and product links move to the target ingredient. This cannot be undone!';

  @override
  String get ingredientMergeSearchHint => 'Search target ingredient';

  @override
  String get ingredientConfirmMerge => 'Confirm merge';

  @override
  String ingredientMergeConfirmText(Object source, Object target) {
    return 'Merge \"$source\" into \"$target\"?';
  }

  @override
  String get ingredientMergeSuccess => 'Merge complete';

  @override
  String get ingredientMergeFailed => 'Merge failed';

  @override
  String get ingredientMergeProposalSubmitted =>
      'Merge proposal submitted and awaiting admin review';

  @override
  String get ingredientDeleteIngredient => 'Delete ingredient';

  @override
  String get ingredientConfirmDelete => 'Confirm delete';

  @override
  String ingredientDeleteConfirmText(Object name) {
    return 'Delete ingredient \"$name\"? This cannot be undone.';
  }

  @override
  String get ingredientDeleted => 'Deleted';

  @override
  String get ingredientDeleteFailed => 'Delete failed';

  @override
  String get ingredientDeleteProposalSubmitted =>
      'Delete proposal submitted and awaiting admin review';

  @override
  String get blacklistTitle => 'Ingredient blacklist';

  @override
  String get blacklistQuickSelect => 'Quick select';

  @override
  String get blacklistSubscribedGroups => 'Subscribed groups';

  @override
  String blacklistGroupTitle(Object name, Object count) {
    return '$name ($count ingredients)';
  }

  @override
  String get blacklistManualAdd => 'Manual additions';

  @override
  String get blacklistManualEmpty => 'No manually added ingredients';

  @override
  String get blacklistSearchLabel =>
      'Search an ingredient to add to the blacklist';

  @override
  String get blacklistSubscribed => 'Group subscribed';

  @override
  String get blacklistUnsubscribed => 'Unsubscribed';

  @override
  String blacklistAddFailed(Object message) {
    return 'Could not add: $message';
  }

  @override
  String blacklistRemoveFailed(Object message) {
    return 'Could not remove: $message';
  }

  @override
  String blacklistActionFailed(Object message) {
    return 'Operation failed: $message';
  }

  @override
  String get hierarchyFactorSection => 'Conversion factor';

  @override
  String get hierarchyFactorDefaultHint => 'Leave empty for 1:1';

  @override
  String get hierarchyFactorParentQuantity => 'Parent quantity';

  @override
  String get hierarchyFactorParentUnit => 'Parent unit';

  @override
  String get hierarchyFactorChildQuantity => 'Child quantity';

  @override
  String get hierarchyFactorChildUnit => 'Child unit';

  @override
  String get hierarchyFactorPreview => 'Equation preview';

  @override
  String get hierarchyFactorIncomplete =>
      'Fill in all factor fields or leave all empty';

  @override
  String ingredientActiveFallbackSummary(Object chain) {
    return 'No direct price (or stale), using fallback/conversion: $chain';
  }

  @override
  String get entityLinksIngredientHint =>
      'For ingredient-to-ingredient conversion, prefer substitute/fallback relations with a conversion factor (maintained on the hierarchy page); links here suit product packaging chains';

  @override
  String get compareTitle => 'Price comparison';

  @override
  String get compareTabOverview => 'Overview';

  @override
  String get compareTabPrices => 'Items';

  @override
  String get compareRegions => 'Regions';

  @override
  String get compareNeedTwoRegions => 'Pick at least two regions to compare';

  @override
  String get compareLowestIndex => 'Lowest';

  @override
  String compareRecordCount(Object count) {
    return '$count records';
  }

  @override
  String compareEntityCount(Object count) {
    return '$count products';
  }

  @override
  String comparePriceIndexTitle(Object base) {
    return 'Price index ($base = 100)';
  }

  @override
  String get comparePriceIndexCaption => 'price index';

  @override
  String compareBasketNote(Object count) {
    return 'Basket of $count products priced in the base region within a year; the trend uses products recorded in every compared region';
  }

  @override
  String get compareBasketTrendTitle => 'Basket price trend';

  @override
  String get compareTrendUnit => '¥/jin (500 g)';

  @override
  String get compareTrendUnitJin => 'jin (500 g)';

  @override
  String get compareByRegion => 'By region';

  @override
  String compareRegionsSuffix(Object count) {
    return 'and $count regions';
  }

  @override
  String get compareEntityTypeIngredient => 'Ingredients';

  @override
  String get compareEntityTypeProduct => 'Products';

  @override
  String get compareSelectEntities => 'Add items';

  @override
  String get compareSearchEntityHint => 'Search by name';

  @override
  String get compareNoEntity => 'No matches';

  @override
  String get compareMatrixTitle => 'Region price comparison';

  @override
  String get compareMatrixEntityCol => 'Item';

  @override
  String get compareNoMatrixData => 'Pick regions and items to compare';

  @override
  String get compareUnassignedNote =>
      'Merchants without a region count in every region';

  @override
  String compareStaleRecord(Object days) {
    return 'last recorded $days days ago';
  }

  @override
  String get compareNoRegionData => 'No price data in these regions';

  @override
  String get compareUnknownRegion => 'Unknown region';

  @override
  String get compareRegionPrices => 'Region prices';

  @override
  String get compareSelectedCount => 'selected';

  @override
  String get navCompare => 'Compare prices';

  @override
  String get compareNoBasketData => 'No basket price data yet';

  @override
  String get compareTabRecipes => 'Recipes & plans';

  @override
  String get compareRecipesSection => 'Recipe costs';

  @override
  String get compareSelectRecipes => 'Add recipes';

  @override
  String get comparePlansSection => 'Plan totals';

  @override
  String get compareSelectPlans => 'Add plans';

  @override
  String get compareDimensionCurrent => 'Current';

  @override
  String get compareTotalsByRegion => 'Totals by region';

  @override
  String get compareRegionCol => 'Region';

  @override
  String get compareMetricCost => 'Cost';

  @override
  String get compareMetricCalories => 'Calories (kcal)';

  @override
  String get compareMetricProtein => 'Protein (g)';

  @override
  String get compareMetricFat => 'Fat (g)';

  @override
  String get compareTabHeatmap => 'Heatmap';

  @override
  String get compareHeatmapModeItem => 'Item prices';

  @override
  String get compareHeatmapModeOverall => 'Overall price level';

  @override
  String get compareHeatmapPickEntity => 'Pick an ingredient or product';

  @override
  String get compareHeatmapOverallNote =>
      'Each merchant colored by its basket price index (map-wide merchant median = 100; different base from the overview index, not directly comparable)';

  @override
  String get compareHeatmapEmpty =>
      'No geocoded merchant prices in the selected regions';

  @override
  String get compareStaleHint => 'Price is stale';

  @override
  String get compareSampleCountUnit => 'items';

  @override
  String get compareAddScopeItem => 'Add custom scope';

  @override
  String get legalPrivacyPolicy => 'Privacy Policy';

  @override
  String get legalTermsOfService => 'Terms of Service';

  @override
  String get legalAgreePrefix => 'I have read and agree to the';

  @override
  String get legalAgreeAnd => 'and';

  @override
  String get legalAgreeRequired =>
      'Please read and accept the Privacy Policy and Terms of Service first';

  @override
  String get legalDocLoadFailed =>
      'Could not load the document, please try again';

  @override
  String get deleteAccountTitle => 'Delete account';

  @override
  String get deleteAccountWarning =>
      'Deleting your account permanently removes the account and its price records, merchants, recipes, plans, favourites, AI settings and images from the server (public content referenced by other users is kept anonymised). Enter your password to confirm.';

  @override
  String get deleteAccountPasswordLabel => 'Current password';

  @override
  String get deleteAccountPasswordRequired => 'Enter your password';

  @override
  String get deleteAccountConfirm => 'Delete account';

  @override
  String get deleteAccountFailed =>
      'Could not delete the account, please try again later';

  @override
  String get deleteAccountWrongPassword => 'Incorrect password';

  @override
  String get deleteAccountUnsupported =>
      'This server version does not support in-app account deletion. Please ask the server administrator to upgrade and try again.';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutVersion => 'Version';

  @override
  String get aboutServer => 'Server';

  @override
  String get aboutContact => 'Contact';

  @override
  String get aboutAiSection => 'AI service';

  @override
  String get aboutMapSection => 'Map service';

  @override
  String get aboutModel => 'Model';

  @override
  String get aboutFilingNo => 'Filing no.';

  @override
  String get aboutApprovalNo => 'Map approval no.';

  @override
  String get aboutAiDisabled =>
      'AI recommendations are disabled on this server';

  @override
  String get aboutMapDisabled => 'Maps are disabled on this server';

  @override
  String get aboutLoadFailedHint =>
      'Could not read the server configuration; showing app information only';

  @override
  String get aboutUpdatedAt => 'Documents updated';

  @override
  String get aiNoticeTitle => 'About AI recommendations';

  @override
  String get aiNoticeBody =>
      'Today\'s recommendations may be generated by AI configured on your server. Your preference, nutrition targets and recipe names are sent to the server and processed by the model service your server administrator configured; AI can be turned off on the server. See the AI service section on the About page for details.';

  @override
  String get aiNoticeViewAbout => 'View AI service details';

  @override
  String get aiNoticeOk => 'Got it';

  @override
  String get aboutApprovalMissing =>
      'Not set (add it under Compliance information on the server)';

  @override
  String get mapApprovalPending => 'approval no. pending';

  @override
  String get aboutMobileVersion => 'App version';

  @override
  String get aboutServerVersion => 'Server version';

  @override
  String get aboutProjectHomepage => 'Project homepage';

  @override
  String get aboutAuthorHomepage => 'Author homepage';

  @override
  String get aboutCopyright => 'Copyright';

  @override
  String get aboutLinkOpenFailed => 'Could not open the link';

  @override
  String get aboutAppleMapName => 'Apple Maps';

  @override
  String get aboutServerVersionMissing =>
      'Not reported (the server is outdated, please upgrade it)';

  @override
  String get productSpecGroup => 'Spec group';

  @override
  String get productSpecGroupNone => 'No spec group';

  @override
  String get productSpecGroupNew => 'New spec group';

  @override
  String get productSpecGroupHint =>
      'Different specs can share the nutrition table';

  @override
  String get productSimilarTitle => 'Similar products';

  @override
  String get productSimilarJoinGroup => 'Join group';

  @override
  String get productSimilarOpen => 'Open';

  @override
  String get productSimilarAppendBarcode => 'Append barcode';

  @override
  String get productSimilarMerge => 'Merge';

  @override
  String get productSimilarBarcodeAppended => 'Barcode appended';

  @override
  String get productSpecGroupManage => 'Product spec groups';

  @override
  String get productSpecGroupCreate => 'New spec group';

  @override
  String productSpecGroupCreateForHint(Object name) {
    return '\"$name\" is not in a spec group yet. The new group will start with it as a member.';
  }

  @override
  String get productSpecGroupName => 'Spec group name';

  @override
  String get productSpecGroupIngredient => 'Linked ingredient';

  @override
  String get productSpecGroupEmpty => 'No spec groups yet';

  @override
  String productSpecGroupMemberCount(int count) {
    return '$count specs';
  }

  @override
  String get productSpecGroupEditNutrition => 'Edit shared nutrition';

  @override
  String get productSpecGroupDelete => 'Delete spec group';

  @override
  String productSpecGroupDeleteConfirm(String name) {
    return 'Delete spec group \"$name\"?';
  }

  @override
  String get productSpecGroupCreated => 'Spec group created';

  @override
  String get productSpecGroupDeleted => 'Spec group deleted';

  @override
  String get productSpecGroupNoComparablePrice => 'Cannot normalize to kg/L';

  @override
  String get productSpecGroupPickProduct =>
      'Pick a product (name/nutrition inherited)';

  @override
  String get productSpecGroupEdit => 'Edit spec group';

  @override
  String get productSpecGroupUpdated => 'Spec group updated';

  @override
  String productSpecAdopt(Object amount, Object unit) {
    return 'Use $amount $unit';
  }

  @override
  String get productSpecAmount => 'Spec amount';

  @override
  String get productSpecUnit => 'Spec unit';

  @override
  String get productSpecUnitNone => 'None';

  @override
  String get productSpecHint =>
      'Pick the package unit (bag/box/bottle…) by hand; amount × spec unit (e.g. 1 bag = 1.2 kg) → saved as default custom unit; leave blank for bulk';

  @override
  String get productSpecPairRequired =>
      'Spec amount and unit must be filled together';

  @override
  String priceJinAnnotation(Object value) {
    return ' (= $value jin)';
  }

  @override
  String get unitPrefMassJinAnnotation => 'Annotate mass quantities in jin';

  @override
  String get unitPrefMassJinAnnotationHint =>
      'Mass quantities on records show a jin note at exact half-jin steps, e.g. \"500 g (= 1 jin)\". Display only.';

  @override
  String get productCreateVariants => 'Create group variants';

  @override
  String productCreateVariantsHint(Object name) {
    return 'Creates variant products in the same spec group for \"$name\" (one tier per line)';
  }

  @override
  String get productVariantsInputLabel => 'Variant tiers';

  @override
  String get productVariantsInputPlaceholder =>
      'Regular\nOrganic\nFrost-kissed';

  @override
  String get productCreateVariantsNote =>
      'Name = base + tier + source spec; copies spec & group, skips barcodes/aliases';

  @override
  String productVariantsCreated(Object count) {
    return 'Created $count variant products';
  }

  @override
  String get productCreateVariantsFailed =>
      'Failed to create variants, please retry';

  @override
  String get productsAggregateByGroup => 'Aggregate by spec group';

  @override
  String productsGroupVariantsCount(Object count) {
    return '$count tiers on this page';
  }

  @override
  String get productSpecPackageUnit => 'Package unit';

  @override
  String get nutritionScanButton => 'Scan label';

  @override
  String get nutritionScanTakePhoto => 'Take photo';

  @override
  String get nutritionScanPickImage => 'Choose photo';

  @override
  String get nutritionScanCropTitle => 'Frame the nutrition label';

  @override
  String get nutritionScanRecognizing => 'Recognising…';

  @override
  String nutritionScanRemaining(int count) {
    return '$count left today';
  }

  @override
  String get nutritionScanLimitReached => 'Today\'s AI attempts are used up';

  @override
  String nutritionScanApplied(int count) {
    return 'Recognised $count nutrients; check them before saving';
  }

  @override
  String nutritionScanProductNameApplied(Object name) {
    return 'Name filled in from the package as “$name”; you can edit it';
  }

  @override
  String get nutritionScanPickFailed =>
      'Could not read the image; try another one';

  @override
  String get nutritionScanFailed => 'Recognition failed; try again later';

  @override
  String get nutritionScanUnitMissing => 'not stated';

  @override
  String get nutritionScanPrivacy =>
      'The photo is sent to the AI service for this recognition only';

  @override
  String nutritionScanWarnValueUnreadable(Object name) {
    return 'The value for “$name” could not be read and was skipped';
  }

  @override
  String nutritionScanWarnUnitUnknown(Object name, Object unit) {
    return 'The unit for “$name” could not be read ($unit) and it was skipped';
  }

  @override
  String nutritionScanWarnDuplicate(Object name) {
    return '“$name” appears more than once; only the first one was kept';
  }

  @override
  String nutritionScanWarnBound(Object name, Object bound, Object value) {
    return '“$name” is labelled “$bound”; entered as $value, please check';
  }

  @override
  String nutritionScanWarnUnreadable(Object name) {
    return '“$name” could not be recognised; add it manually';
  }

  @override
  String get nutritionScanWarnBasisFallback =>
      'The nutrition basis could not be read; filled in as per 100 g, please check';
}
