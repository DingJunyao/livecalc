import 'dart:async';
import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/shell_app_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/models/entity_unit.dart';
import '../../../shared/models/nutrition.dart';
import '../../../shared/utils/nutrition_basis.dart';
import '../../../shared/screens/entity_units_draft_screen.dart';
import '../../../shared/screens/nutrition_edit_screen.dart';
import '../../../shared/services/entity_draft_persist.dart';
import '../../../shared/utils/draft_units.dart';
import '../../../shared/utils/spec_parser.dart';
import '../../../shared/utils/pack_unit_order.dart';
import '../../../shared/widgets/alias_tags_field.dart';
import '../../entities/repositories/entity_repository.dart';
import '../../ingredients/models/ingredient.dart';
import '../../ingredients/providers/ingredient_provider.dart';
import '../../ingredients/repositories/ingredient_repository.dart';
import '../../prices/providers/price_provider.dart';
import '../models/product.dart';
import '../repositories/product_repository.dart';
import '../../../shared/widgets/barcode_scanner_sheet.dart';
import '../../../shared/widgets/loading_overlay.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/widgets/save_action_button.dart';
import '../../../shared/widgets/form_exit_guard.dart';
import '../../profile/providers/save_button_position_provider.dart';

class ProductFormPrefill {
  final String barcode;
  final String name;
  final String brand;

  const ProductFormPrefill({
    this.barcode = '',
    this.name = '',
    this.brand = '',
  });
}

class ProductFormResult {
  final bool saved;
  final bool pending;
  final String message;
  final Product? product;

  const ProductFormResult({
    required this.saved,
    required this.pending,
    required this.message,
    this.product,
  });
}

class ProductFormScreen extends ConsumerStatefulWidget {
  final Ingredient? fixedIngredient;
  final Product? product;
  final ProductRepository? repository;
  final IngredientRepository? ingredientRepository;

  /// 测试注入：单位/密度参照数据来源（缺省走真实接口）。
  final EntityRepository? entityRepository;

  /// 测试注入：草稿落库器（缺省按 isAdmin 现场构造）。
  final EntityDraftPersister? draftPersister;
  final bool isAdmin;
  final ProductFormPrefill? prefill;
  final Future<String?> Function(BuildContext context)? scanner;

  const ProductFormScreen({
    super.key,
    this.fixedIngredient,
    this.product,
    this.repository,
    this.ingredientRepository,
    this.entityRepository,
    this.draftPersister,
    this.isAdmin = false,
    this.prefill,
    this.scanner,
  });

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  late final ProductRepository _productRepository;
  late final IngredientRepository _ingredientRepository;
  late final EntityRepository _entityRepository;
  late final TextEditingController _nameController;
  late final TextEditingController _barcodeController;
  final List<String> _barcodes = [];
  List<Map<String, dynamic>> _specGroups = [];
  int? _specGroupId;
  String _newSpecGroupName = '';
  // 规格（净含量/包装量）：记价默认数量优先按它预填；单位下拉 mass/volume。
  // 包装单位（袋/包/盒…）不是商品表字段——三元组齐时作为一行自定义单位草稿
  // （is_default）随保存落库，记价默认单位联动（自动切「袋」）与换算链随之生效；
  // 散装商品三项留空即可保存。
  late final TextEditingController _specAmountController;
  int? _specUnitId;
  int? _specPackageUnitId;
  List<GlobalUnitOption> _specUnits = const [];
  List<GlobalUnitOption> _packUnits = const [];
  List<Map<String, dynamic>> _similarProducts = [];
  Timer? _similarDebounce;
  late final TextEditingController _newSpecGroupNameController;
  late final TextEditingController _ingredientSearchController;
  final FocusNode _ingredientFocusNode = FocusNode();
  Timer? _ingredientSearchDebounce;
  Completer<List<Ingredient>>? _ingredientSearchCompleter;
  int _ingredientSearchSeq = 0;
  String? _ingredientSearchQuery;
  List<String> _aliases = const [];
  List<String> _tags = const [];
  Ingredient? _selectedIngredient;
  bool _createNewIngredient = false;

  /// 开启「新增对应原料」前的已选原料：关闭开关时恢复，避免固定原料场景
  /// 界面还显示旧原料但保存时被判为「未选原料」。
  Ingredient? _ingredientBeforeCreateNew;
  // 「新增对应原料」的输入项：独立的原料名称 / 分类 / 别名，不复用商品自身的
  // 品牌与别名状态（别名与商品别名含义不同）。
  late final TextEditingController _newIngredientNameController;
  int? _newIngredientCategoryId;
  List<String> _newIngredientAliases = const [];
  bool _barcodeLoading = false;
  bool _appendingBarcode = false;
  bool _searching = false;
  bool _loading = false;
  bool _saving = false;

  /// 点选原料后的保护窗口：窗口期内 `onChanged` 不清空已选原料。
  ///
  /// 程序化赋值（onSelected 设置文本）不会触发 `TextField.onChanged`，但输入法
  /// 在点选后仍可能补发滞留的组合态/上屏回声（时序相关、概率出现），文本与所选
  /// 原料名不一致时会把刚选好的原料静默清空，保存时误报「请选择关联的原料」。
  bool _ignoreIngredientTextChanges = false;
  Timer? _ingredientSelectionGuardTimer;
  // 我的权重覆盖（仅编辑态显示；个人偏好不走审核）
  bool _myWeightEnabled = false;
  int _myWeight = 50;
  int _globalWeight = 50;

  /// 表单载入时的商品名（用于判断保存时是否真的改名 → 决定要不要刷新价格列表）
  String _initialName = '';

  /// 表单载入时的关联原料 id：保存时对比判断是否换绑原料（触发引用调和）
  int? _initialIngredientId;

  /// 最近一次**选中**的关联原料 id：草稿单位里的引用指向它。
  ///
  /// 不能直接用 `_selectedIngredient?.id`：在搜索框里打字时 `onChanged` 会先把选中
  /// 清空（用户往往只是想重打），等 `onSelected` 触发时已经读不到「原来引用的是哪个
  /// 原料的单位」，于是无从按名字改指向、只能误删。
  int? _lastSelectedIngredientId;

  // 新增商品时先填好的「自定义单位 / 营养信息」草稿：商品创建成功后才落库
  final List<EntityUnit> _draftUnits = [];
  List<NutrientEntry> _draftNutrients = const [];

  /// 草稿营养的基准（「每 X 单位」）：与营养素一起落库
  NutritionBasis _draftNutritionBasis = const NutritionBasis();
  // 单位草稿的参照数据（全局单位、关联原料的单位与密度），进入草稿页前懒加载
  List<GlobalUnitOption> _globalUnitOptions = const [];
  List<EntityUnit> _inheritedUnits = const [];
  double _draftDensityKgM3 = 1000;
  bool _loadingDraftUnits = false;
  bool _draftUnitsLoaded = false;
  int? _draftReferenceIngredientId;

  bool get _isEdit => widget.product != null;

  /// 规格数量显示文本：整数不带小数点（300 而不是 300.0）。
  static String _specAmountText(double? amount) {
    if (amount == null) return '';
    return amount == amount.roundToDouble()
        ? amount.round().toString()
        : amount.toString();
  }

  /// 名称里检测到的规格建议（尚未填规格时展示；主规格在尾部，倒序排前，最多 3 个）。
  List<ParsedSpec> get _specSuggestions {
    final amount = double.tryParse(_specAmountController.text.trim());
    if (amount != null && amount > 0) return const [];
    return parseSpecs(_nameController.text).reversed.take(3).toList();
  }

  /// 一键采用名称里解析出的规格：只填「数量+标准单位」（包装单位由人在下拉里选，
  /// 名称里一般不会写「一袋」）。单位匹配对 name 或 abbreviation 都要命中
  /// （units 表 name 是「千克/克/升/毫升」，abbreviation 才是 kg/g/L/mL）。
  void _adoptSpec(ParsedSpec s) {
    setState(() {
      _specAmountController.text = _specAmountText(s.amount);
      for (final u in _specUnits) {
        if (u.name == s.unit || u.abbreviation == s.unit) {
          _specUnitId = u.id;
          break;
        }
      }
    });
  }

  /// 规格单位候选：全局 mass/volume；包装单位候选：count。
  /// 失败保持空，不阻塞表单（保存规格数量时单位缺失静默不落 spec）。
  Future<void> _loadSpecUnits() async {
    try {
      final rows = await _entityRepository.listGlobalUnits();
      final units = [
        for (final row in rows) GlobalUnitOption.fromJson(row),
      ];
      if (mounted) {
        setState(() {
          _specUnits = units
              .where((u) => u.unitType == 'mass' || u.unitType == 'volume')
              .toList();
          _packUnits = sortPackUnitOptions(
              units.where((u) => u.unitType == 'count').toList(),
              (u) => u.name);
        });
      }
    } catch (_) {
      // 拉不到就只有「无」一项；散装/半填时静默不落规格
    }
  }

  /// 新建态：规格三元组（包装单位 = 数量 × 标准单位）→ 单位草稿一行（同名覆盖，
  /// is_default）。三元组不全则不动（散装/半填静默）。
  void _upsertSpecDraftFromForm() {
    final pkg = _packUnits.where((u) => u.id == _specPackageUnitId).toList();
    final std = _specUnits.where((u) => u.id == _specUnitId).toList();
    final amount = double.tryParse(_specAmountController.text.trim());
    if (pkg.isEmpty || std.isEmpty || amount == null || amount <= 0) return;
    _draftUnits.removeWhere((u) => u.unitName == pkg.first.name);
    _draftUnits.add(EntityUnit(
      id: nextDraftUnitId(_draftUnits),
      unitName: pkg.first.name,
      weightPerUnit: amount,
      isDefault: true,
      weightUnitId: std.first.id,
    ));
  }

  /// 编辑态：把规格三元组同步为商品自定义默认单位（同名行更新，否则创建）。
  /// 失败只留痕，不阻塞商品保存（普通用户的修改走待审）。
  Future<void> _syncSpecPackageUnit(int productId) async {
    final pkg = _packUnits.where((u) => u.id == _specPackageUnitId).toList();
    final std = _specUnits.where((u) => u.id == _specUnitId).toList();
    final amount = double.tryParse(_specAmountController.text.trim());
    if (pkg.isEmpty || std.isEmpty || amount == null || amount <= 0) return;
    try {
      final units = await _entityRepository.listUnits('product', productId);
      final existing =
          units.where((u) => u.unitName == pkg.first.name).toList();
      if (existing.isNotEmpty) {
        await _entityRepository.updateUnit(
          'product',
          productId,
          existing.first.id,
          weightPerUnit: amount,
          weightUnitId: std.first.id,
          weightUnitOverrideId: null,
          isDefault: true,
          isAdmin: widget.isAdmin,
        );
      } else {
        await _entityRepository.createUnit(
          'product',
          productId,
          unitName: pkg.first.name,
          weightPerUnit: amount,
          weightUnitId: std.first.id,
          isDefault: true,
          isAdmin: widget.isAdmin,
        );
      }
    } catch (error, stackTrace) {
      log('ProductFormScreen: 包装单位换算同步失败',
          name: 'product_form', error: error, stackTrace: stackTrace);
    }
  }

  /// 编辑态初值：商品「默认单位」自定义行（如 1袋=1.2kg）反推包装单位/数量/标准单位
  /// （仅填充空位，不覆盖用户已填内容）。失败静默。
  Future<void> _loadSpecTripleFromUnits(int productId) async {
    try {
      final units = await _entityRepository.listUnits('product', productId);
      final defaults = units
          .where((u) =>
              u.isDefault &&
              u.weightPerUnit != null &&
              u.weightUnitId != null)
          .toList();
      if (defaults.isEmpty) return;
      final unit = defaults.first;
      final rows = await _entityRepository.listGlobalUnits();
      final globals = [for (final row in rows) GlobalUnitOption.fromJson(row)];
      final std = globals
          .where((g) =>
              g.id == unit.weightUnitId &&
              (g.unitType == 'mass' || g.unitType == 'volume'))
          .toList();
      final pack = globals
          .where((g) => g.unitType == 'count' && g.name == unit.unitName)
          .toList();
      if (!mounted) return;
      setState(() {
        if (_specAmountController.text.trim().isEmpty) {
          _specAmountController.text = _specAmountText(unit.weightPerUnit);
        }
        if (std.isNotEmpty) _specUnitId ??= std.first.id;
        if (pack.isNotEmpty) _specPackageUnitId ??= pack.first.id;
      });
    } catch (_) {
      // 拉不到就留空
    }
  }

  /// 新增态字段快照：prefill（扫码带入）算作初始值，不算「写过信息」。
  late final String _initialNameText;
  late String _initialBarcodesText;

  /// 是否在新增态下写过任何信息（字段变化/关联原料/别名/新增对应原料/草稿）。
  bool get _hasUnsavedInput =>
      !_isEdit &&
      (_nameController.text.trim() != _initialNameText ||
          _barcodes.join(',') != _initialBarcodesText ||
          _aliases.isNotEmpty ||
          _createNewIngredient ||
          _newIngredientNameController.text.trim().isNotEmpty ||
          _newIngredientAliases.isNotEmpty ||
          _selectedIngredient?.id != widget.fixedIngredient?.id ||
          _specAmountController.text.trim().isNotEmpty ||
          _specPackageUnitId != null ||
          _draftUnits.isNotEmpty ||
          _draftNutrients.isNotEmpty);

  int get _draftNutrientCount => _draftNutrients
      // 显式 0 也是有效记录（与「没填」区分）
      .where((entry) => entry.label.trim().isNotEmpty && entry.value >= 0)
      .length;

  @override
  void initState() {
    super.initState();
    _productRepository = widget.repository ?? ProductRepository();
    _ingredientRepository =
        widget.ingredientRepository ?? IngredientRepository();
    _entityRepository = widget.entityRepository ?? EntityRepository();
    final initialProduct = widget.product?.mergedWithPending();
    _nameController = TextEditingController(
      text: widget.prefill?.name ?? initialProduct?.name,
    );
    _barcodeController = TextEditingController(
      text: widget.prefill?.barcode ?? initialProduct?.barcode,
    );
    _barcodes.addAll(
      (initialProduct?.barcodes.isNotEmpty ?? false)
          ? initialProduct!.barcodes
          : <String>[
              if ((widget.prefill?.barcode ?? initialProduct?.barcode ?? '').isNotEmpty)
                widget.prefill?.barcode ?? initialProduct!.barcode!,
            ],
    );
    _ingredientSearchController = TextEditingController();
    _newIngredientNameController = TextEditingController();
    _newSpecGroupNameController = TextEditingController();
    _specAmountController = TextEditingController(
      text: _specAmountText(initialProduct?.specAmount),
    );
    _specUnitId = initialProduct?.specUnitId;
    unawaited(_loadSpecUnits());
    _selectedIngredient = widget.fixedIngredient;
    if (widget.fixedIngredient != null) {
      unawaited(_loadSpecGroups());
    }
    _initialName = _nameController.text.trim();
    _initialIngredientId =
        initialProduct?.ingredientId ?? widget.fixedIngredient?.id;
    _lastSelectedIngredientId = _initialIngredientId;
    _initialNameText = _nameController.text.trim();
    _initialBarcodesText = _barcodes.join(',');
    _specGroupId = initialProduct?.specGroupId;

    if (_isEdit) {
      _loading = true;
      Future.microtask(_loadProduct);
    }
  }

  @override
  void dispose() {
    _cancelPendingIngredientSearch();
    _ingredientSelectionGuardTimer?.cancel();
    _nameController.dispose();
    _barcodeController.dispose();
    _ingredientSearchController.dispose();
    _newIngredientNameController.dispose();
    _newSpecGroupNameController.dispose();
    _specAmountController.dispose();
    _ingredientFocusNode.dispose();
    _similarDebounce?.cancel();
    super.dispose();
  }

  Future<void> _loadProduct() async {
    final l10n = AppLocalizations.of(context);
    try {
      final product = (await _productRepository.getProduct(widget.product!.id))
          .mergedWithPending();
      // 我的权重覆盖与商品信息并行加载；失败不阻塞表单（与 web 行为一致）
      MyWeightInfo? myWeight;
      try {
        myWeight = await _productRepository.getMyWeight(widget.product!.id);
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _nameController.text = product.name;
        _initialName = product.name.trim();
        _barcodes
          ..clear()
          ..addAll(product.barcodes.isNotEmpty ? product.barcodes : <String>[if (product.barcode != null && product.barcode!.isNotEmpty) product.barcode!]);
        _barcodeController.clear();
        _initialBarcodesText = _barcodes.join(',');
        _specGroupId = product.specGroupId;
        _specAmountController.text = _specAmountText(product.specAmount);
        _specUnitId = product.specUnitId;
        unawaited(_loadSpecTripleFromUnits(product.id));
        _aliases = List.of(product.aliases);
        _tags = List.of(product.tags);
        _selectedIngredient = product.ingredientId == null
            ? null
            : Ingredient(
                id: product.ingredientId!,
                name: product.ingredientName ?? '',
              );
        _ingredientSearchController.text = _selectedIngredient?.name ?? '';
        _initialIngredientId = product.ingredientId;
        _lastSelectedIngredientId = product.ingredientId;
        if (myWeight != null) {
          _myWeightEnabled = myWeight.source == 'override';
          _myWeight = myWeight.overrideWeight ?? myWeight.globalWeight;
          _globalWeight = myWeight.globalWeight;
        }
        _loading = false;
      });
      unawaited(_loadSpecGroups());
      unawaited(_loadSimilar());
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
        _showError(l10n.productLoadFailed);
      }
    }
  }

  /// 搜索关联原料（供 Autocomplete.optionsBuilder 异步调用）。
  ///
  /// 中文 IME 会在一次提交前产生多个组合态文本；等待输入稳定后再请求，
  /// 避免中间拼音触发请求风暴并与最终中文结果竞争。
  Future<List<Ingredient>> _searchIngredients(String query) {
    final q = query.trim();
    // RawAutocomplete invokes optionsBuilder again when IME finalizes a
    // composition even though the text is unchanged. Reuse the in-flight
    // search instead of restarting it: a restarted future would be discarded
    // by the second call (shouldUpdateOptions is false), which left the
    // dropdown empty after the spinner stopped.
    if (q.isNotEmpty &&
        _ingredientSearchQuery == q &&
        _ingredientSearchCompleter != null &&
        !_ingredientSearchCompleter!.isCompleted) {
      return _ingredientSearchCompleter!.future;
    }

    final seq = ++_ingredientSearchSeq;
    _cancelPendingIngredientSearch();

    if (q.isEmpty) {
      if (mounted && _searching) setState(() => _searching = false);
      return Future.value(const <Ingredient>[]);
    }

    final completer = Completer<List<Ingredient>>();
    _ingredientSearchCompleter = completer;
    _ingredientSearchQuery = q;
    if (mounted) setState(() => _searching = true);
    _ingredientSearchDebounce =
        Timer(const Duration(milliseconds: 300), () async {
      try {
        final result = await _ingredientRepository.search(
          search: q,
          limit: 20,
        );
        final isCurrent = mounted && seq == _ingredientSearchSeq;
        if (isCurrent) setState(() => _searching = false);
        _completeIngredientSearch(
          completer,
          seq == _ingredientSearchSeq ? result.items : const <Ingredient>[],
        );
      } catch (_) {
        if (mounted && seq == _ingredientSearchSeq) {
          setState(() => _searching = false);
        }
        _completeIngredientSearch(completer, const <Ingredient>[]);
      }
    });
    return completer.future;
  }

  void _cancelPendingIngredientSearch() {
    _ingredientSearchDebounce?.cancel();
    _ingredientSearchDebounce = null;

    final completer = _ingredientSearchCompleter;
    _ingredientSearchCompleter = null;
    _ingredientSearchQuery = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete(const <Ingredient>[]);
    }
  }

  void _completeIngredientSearch(
    Completer<List<Ingredient>> completer,
    List<Ingredient> result,
  ) {
    if (_ingredientSearchCompleter != completer) return;
    _ingredientSearchCompleter = null;
    _ingredientSearchQuery = null;
    if (!completer.isCompleted) completer.complete(result);
  }

  void _addBarcode() {
    final code = _barcodeController.text.trim();
    _scheduleSimilar();
    if (code.isEmpty) return;
    if (!_barcodes.contains(code)) {
      setState(() => _barcodes.add(code));
    }
    _barcodeController.clear();
  }

  Future<void> _loadSpecGroups() async {
    final ingredientId = _selectedIngredient?.id;
    if (ingredientId == null) {
      if (mounted) setState(() => _specGroups = []);
      return;
    }
    try {
      final rows = await _productRepository.listSpecGroups(ingredientId);
      if (!mounted) return;
      if (rows.isEmpty && _specGroups.isEmpty) return;
      setState(() {
        _specGroups = rows;
        if (_specGroupId != null &&
            !rows.any((row) => row['id'] == _specGroupId)) {
          _specGroupId = null;
        }
      });
    } catch (_) {
      if (mounted) setState(() => _specGroups = []);
    }
  }

  void _scheduleSimilar() {
    _similarDebounce?.cancel();
    _similarDebounce = Timer(const Duration(milliseconds: 350), _loadSimilar);
  }

  Future<void> _loadSimilar() async {
    final name = _nameController.text.trim();
    final barcode = _barcodes.isNotEmpty ? _barcodes.first : '';
    if (name.isEmpty && barcode.isEmpty) {
      if (mounted) setState(() => _similarProducts = []);
      return;
    }
    try {
      final rows = await _productRepository.findSimilar(
        name: name,
        ingredientId: _selectedIngredient?.id,
        barcode: barcode,
        excludeProductId: widget.product?.id,
      );
      if (!mounted) return;
      if (rows.isEmpty && _similarProducts.isEmpty) return;
      setState(() => _similarProducts = rows);
    } catch (_) {
      if (mounted) setState(() => _similarProducts = []);
    }
  }

  /// 相似商品还没有规格组：先问规格组名称（默认用它自己的名字，可改），以它为
  /// 初始成员建组。取消返回 null；重名等错误留在对话框里，改名后可直接重试。
  Future<Map<String, dynamic>?> _createGroupFromSuggestion(
    Map<String, dynamic> item,
  ) async {
    final l10n = AppLocalizations.of(context);
    final targetId = item['id'];
    final ingredientId = item['ingredient_id'];
    if (targetId is! int || ingredientId is! int) return null;
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => _SpecGroupNameDialog(
        title: l10n.productSpecGroupCreate,
        hintText: l10n.productSpecGroupCreateForHint(
          (item['name'] ?? '').toString(),
        ),
        initialName: (item['name'] ?? '').toString(),
        nameLabel: l10n.productSpecGroupName,
        cancelLabel: l10n.commonCancel,
        confirmLabel: l10n.commonConfirm,
        fallbackError: l10n.commonSaveFailedRetry,
        create: (name) => _productRepository.createSpecGroup(
          name: name,
          ingredientId: ingredientId,
          initialProductId: targetId,
        ),
      ),
    );
  }

  Future<void> _applyJoinGroup(Map<String, dynamic> item) async {
    final l10n = AppLocalizations.of(context);
    int? groupId = item['spec_group_id'] is int ? item['spec_group_id'] as int : null;
    Map<String, dynamic>? createdGroup;
    try {
      if (groupId == null) {
        // 从相似商品建组：名称先问过用户；把它作为初始成员，当前商品保存时再加入，
        // 两个商品同组。取消则什么都不建
        createdGroup = await _createGroupFromSuggestion(item);
        if (createdGroup == null || !mounted) return;
        groupId = createdGroup['id'] is int ? createdGroup['id'] as int : null;
      }
      if (groupId == null) return;
      if (!mounted) return;
      setState(() {
        _specGroupId = groupId;
        _newSpecGroupName = '';
        _newSpecGroupNameController.text = '';
        // 新组先就地补进下拉：这一帧 value 必须在 items 里，否则
        // DropdownButtonFormField 直接断言失败（等 _loadSpecGroups 返回就来不及了）
        if (createdGroup != null &&
            !_specGroups.any((row) => row['id'] == groupId)) {
          _specGroups = [..._specGroups, createdGroup];
        }
      });
      await _loadSpecGroups();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.productSpecGroupCreated)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.commonSaveFailedRetry)),
      );
    }
  }

  Future<void> _saveSpecGroupAssignment(int productId) async {
    final groupName = _newSpecGroupName.trim();
    if (groupName.isNotEmpty) {
      final group = await _productRepository.createSpecGroup(
        name: groupName,
        ingredientId: _selectedIngredient!.id,
        initialProductId: productId,
      );
      _specGroupId = group['id'] is int ? group['id'] as int : null;
    } else {
      await _productRepository.setSpecGroup(productId, _specGroupId);
    }
  }

  /// 表单里「等待归属」的条码：新增态是全部已添加的条码；编辑态只算新加的
  /// （原有条码已经属于本商品，再追加给别的商品只会撞「条码已存在」）。
  List<String> _pendingBarcodes() {
    final own = widget.product?.barcodes ?? const <String>[];
    final codes = _barcodes.where((code) => !own.contains(code)).toList();
    final typed = _barcodeController.text.trim();
    if (typed.isNotEmpty && !codes.contains(typed)) codes.add(typed);
    return codes;
  }

  /// 把表单里的条码追加给相似商品——用户确认「这就是同一个商品，只是条码不同」。
  ///
  /// 新增态：条码已经归到旧商品上，新增流程到此结束，把旧商品带回给调用方
  /// （来自记价页时直接回填旧商品）。编辑态：只把已追加的条码从当前表单移走，
  /// 留在本页继续编辑，否则保存时会拿这个条码再建一次。
  Future<void> _appendBarcodeToSuggestion(Map<String, dynamic> item) async {
    final l10n = AppLocalizations.of(context);
    final targetId = item['id'];
    final codes = _pendingBarcodes();
    if (codes.isEmpty || targetId is! int) return;
    setState(() => _appendingBarcode = true);
    var appended = 0;
    try {
      for (final code in codes) {
        await _productRepository.addBarcode(targetId, code);
        appended++;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.productSimilarBarcodeAppended)),
      );
      if (_isEdit) {
        setState(() {
          _appendingBarcode = false;
          _barcodes.removeWhere(codes.contains);
          if (codes.contains(_barcodeController.text.trim())) {
            _barcodeController.clear();
          }
        });
        _scheduleSimilar();
        return;
      }
      // 带回旧商品的完整信息（单位 / 关联原料）；读取失败时退回相似商品行里的基本字段
      var product = Product(
        id: targetId,
        name: (item['name'] ?? '').toString(),
        ingredientId: item['ingredient_id'] is int ? item['ingredient_id'] as int : null,
      );
      try {
        product = await _productRepository.getProduct(targetId);
      } catch (_) {}
      if (!mounted) return;
      Navigator.of(context).pop(
        ProductFormResult(
          saved: true,
          pending: false,
          message: l10n.productSimilarBarcodeAppended,
          product: product,
        ),
      );
      return;
    } catch (error) {
      // 部分条码已追加成功：把它们从表单移走，重试时只补剩下的
      if (mounted) {
        final done = codes.take(appended).toSet();
        setState(() {
          _appendingBarcode = false;
          _barcodes.removeWhere(done.contains);
        });
        _showError(_serverErrorDetail(error) ?? l10n.commonSaveFailedRetry);
      }
      return;
    }
  }

  Future<void> _mergeIntoSuggestion(Map<String, dynamic> item) async {
    final targetId = item['id'];
    if (!_isEdit || targetId is! int) return;
    final l10n = AppLocalizations.of(context);
    try {
      final result = await _productRepository.mergeIntoProduct(
        widget.product!.id,
        targetProductId: targetId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.pending ? result.message : l10n.productMergeSuccess)),
      );
      if (!result.pending) context.pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.productMergeFailed)),
        );
      }
    }
  }

  Future<void> _scanBarcode() async {
    final scanner = widget.scanner ?? showBarcodeScannerSheet;
    final code = await scanner(context);
    if (code == null || code.trim().isEmpty || !mounted) return;
    setState(() => _barcodeLoading = true);
    try {
      final result = await _productRepository.lookupBarcode(code);
      if (!mounted) return;
      // hasEnabledProviders 在本库命中时为 false（后端提前返回），不能拿它早退，
      // 否则扫已建档商品等于没反应。
      final l10n = AppLocalizations.of(context);
      if (!result.found) {
        setState(() {
          if (!_barcodes.contains(code.trim())) _barcodes.add(code.trim());
        });
        _scheduleSimilar();
        _showBarcodeHint(l10n.productBarcodeNotFound);
        return;
      }
      if (result.product.id != null) {
        // 条码已属于本库已有商品：不重复添加，提示直接使用该商品。
        _showBarcodeHint(
          l10n.productBarcodeExists(result.product.name ?? code),
        );
        return;
      }
      setState(() {
        if (!_barcodes.contains(code.trim())) _barcodes.add(code.trim());
        if (_nameController.text.trim().isEmpty) {
          final brand = (result.product.brand ?? '').trim();
          final name = (result.product.name ?? '').trim();
          _nameController.text = brand.isNotEmpty && name.isNotEmpty && !name.contains(brand)
              ? '$brand $name'
              : name;
        }
      });
    } catch (_) {
      // 外部服务失败时保留扫码得到的条码，用户可以继续手工填写。
      if (!_barcodes.contains(code.trim())) {
        setState(() => _barcodes.add(code.trim()));
      }
    } finally {
      if (mounted) setState(() => _barcodeLoading = false);
    }
  }

  void _showBarcodeHint(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// 表单错误统一走 SnackBar（与商家/记价表单一致），
  /// 不再用页面底部的内联红字。
  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// 后端错误里可读的 detail（如「条码已存在」）；取不到返回 null，
  /// 由调用方落到通用的「保存失败，请重试」。
  static String? _serverErrorDetail(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        final detail = data['detail'];
        if (detail is String && detail.trim().isNotEmpty) {
          return detail.trim();
        }
      }
    }
    return null;
  }

  /// 点选原料后开启保护窗口：窗口期内忽略 `onChanged` 的清空判定，
  /// 吸收输入法补发的组合态/上屏回声（见 `_ignoreIngredientTextChanges`）。
  void _armIngredientSelectionGuard() {
    _ingredientSelectionGuardTimer?.cancel();
    _ignoreIngredientTextChanges = true;
    _ingredientSelectionGuardTimer =
        Timer(const Duration(milliseconds: 300), () {
      _ignoreIngredientTextChanges = false;
    });
  }

  /// 开关「新增对应原料」：开启后关联原料下拉隐藏，必须清掉已选原料，
  /// 否则商品可能仍挂到旧原料上（与 web 行为一致）。
  ///
  /// 关联原料里只输入了文字、还没匹配到具体原料时，把这段文字带到
  /// 「新原料名称」；已匹配到已有原料时不复制（那是已有原料的名字）。
  void _setCreateNewIngredient(bool enabled) {
    final typed = _ingredientSearchController.text.trim();
    final hadMatchedIngredient = _selectedIngredient != null;
    setState(() {
      _createNewIngredient = enabled;
      if (enabled) {
        if (!hadMatchedIngredient &&
            typed.isNotEmpty &&
            _newIngredientNameController.text.trim().isEmpty) {
          _newIngredientNameController.text = typed;
        }
        _ingredientBeforeCreateNew = _selectedIngredient;
        _selectedIngredient = null;
        _ingredientSearchController.clear();
      } else {
        // 关掉开关：恢复开启前的选择（固定原料场景尤其需要）
        _selectedIngredient =
            _ingredientBeforeCreateNew ?? widget.fixedIngredient;
        _ingredientSearchController.text = _selectedIngredient?.name ?? '';
        _ingredientBeforeCreateNew = null;
      }
    });
    if (enabled) _cancelPendingIngredientSearch();
  }

  /// 「新增对应原料」的分类下拉（与原料表单一致，默认「未分类」）。
  Widget _buildNewIngredientCategoryField() {
    final l10n = AppLocalizations.of(context);
    final categoriesAsync = ref.watch(ingredientCategoriesProvider);
    return categoriesAsync.when(
      data: (categories) => DropdownButtonFormField<int?>(
        initialValue: _newIngredientCategoryId,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: l10n.ingredientCategory,
          border: const OutlineInputBorder(),
        ),
        items: [
          DropdownMenuItem<int?>(
            value: null,
            child: Text(l10n.ingredientUncategorized),
          ),
          for (final category in categories)
            DropdownMenuItem<int?>(
              value: category.id,
              child: Text(category.localizedDisplayName(l10n)),
            ),
        ],
        onChanged: (value) => setState(() => _newIngredientCategoryId = value),
      ),
      loading: () => DropdownButtonFormField<int?>(
        items: null,
        // 与已加载分支一致：不加 isExpanded 时加载提示文字很长会把内部 Row 撑破
        isExpanded: true,
        disabledHint: Text(l10n.ingredientCategoriesLoading),
        onChanged: null,
        decoration: InputDecoration(
          labelText: l10n.ingredientCategory,
          border: const OutlineInputBorder(),
        ),
      ),
      error: (_, __) => Text(l10n.ingredientCategoriesLoadFailed),
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showError(l10n.productNameRequired);
      return;
    }
    // 规格：数量+标准单位成对才落 spec_*；半对静默不落（散装商品三项留空即可
    // 保存，不再阻断）。包装单位换算（袋=1.2kg）在商品落库后写入自定义单位。
    final specAmount = double.tryParse(_specAmountController.text.trim());
    final hasSpec =
        specAmount != null && specAmount > 0 && _specUnitId != null;
    if (_selectedIngredient == null && !_createNewIngredient) {
      _showError(l10n.productSelectIngredientOrCreate);
      return;
    }
    // 新增态勾选「新增对应原料」：先按填写的原料名（留空则商品名）创建原料。
    // reuseExisting 避免同名原料已存在时报错；createSameNameProduct=false 避免
    // 后端原料接口顺手补一个同名商品（商品由本页创建）。
    if (!_isEdit && _createNewIngredient) {
      final ingredientName = _newIngredientNameController.text.trim();
      final targetName = ingredientName.isEmpty ? name : ingredientName;
      setState(() => _saving = true);
      try {
        final previousIngredientId = _lastSelectedIngredientId;
        final ingredient = await _ingredientRepository.createIngredient(
          name: targetName,
          categoryId: _newIngredientCategoryId,
          aliases: _newIngredientAliases,
          reuseExisting: true,
          createSameNameProduct: false,
        );
        if (!mounted) return;
        _selectedIngredient = ingredient;
        // 换成新建原料：草稿单位里引用旧原料独有单位的行先按同名改指向（与手动
        // 选原料同口径；草稿为空时该调用直接返回，不会发请求）。
        await _reconcileDraftUnitsForIngredient(
          ingredient.id,
          previousIngredientId,
        );
        if (!mounted) return;
        _lastSelectedIngredientId = ingredient.id;
      } catch (e) {
        if (mounted) {
          setState(() => _saving = false);
          _showError(l10n.productCreateIngredientFailed);
        }
        return;
      }
    }
    setState(() {
      _saving = true;
    });
    try {
      Product? createdProduct;
      ProductMutationResult? result;
      if (_isEdit) {
        final ingredientChanged =
            _selectedIngredient!.id != _initialIngredientId;
        result = await _productRepository.updateProduct(
          widget.product!.id,
          isAdmin: widget.isAdmin,
          name: name,
          ingredientId: _selectedIngredient!.id,
          barcode: _barcodes.isNotEmpty ? _barcodes.first : null,
          aliases: _aliases,
          tags: _tags,
          includeSpec: hasSpec,
          specAmount: hasSpec ? specAmount : null,
          specUnitId: hasSpec ? _specUnitId : null,
        );
        // 主条码随 updateProduct 提交；其余条码是子资源：新增直接生效，删除普通用户走审核
        final originalBarcodes = widget.product?.barcodes ?? const <String>[];
        final secondary = _barcodes.length > 1 ? _barcodes.sublist(1) : const <String>[];
        for (final code in secondary) {
          if (!originalBarcodes.contains(code)) {
            await _productRepository.addBarcode(widget.product!.id, code);
          }
        }
        if (originalBarcodes.isNotEmpty) {
          final rows = await _productRepository.listBarcodes(widget.product!.id);
          for (final code in originalBarcodes) {
            if (_barcodes.contains(code)) continue;
            Map<String, dynamic>? row;
            for (final item in rows) {
              if (item['barcode'] == code) {
                row = item;
                break;
              }
            }
            if (row != null && row['id'] is int) {
              await _productRepository.deleteBarcode(row['id'] as int);
            }
          }
        }
        if (_newSpecGroupName.trim().isNotEmpty ||
            _specGroupId != (widget.product?.specGroupId)) {
          await _saveSpecGroupAssignment(widget.product!.id);
        }
        // 包装单位换算（袋=1.2kg）同步为商品自定义默认单位（同名更新/新建）
        if (hasSpec && _specPackageUnitId != null) {
          await _syncSpecPackageUnit(widget.product!.id);
        }
        if (!mounted) return;
        // 只有变更真正落地（管理员直写）才调和：普通用户的换绑走待审，可能被驳回
        if (ingredientChanged && !result.pending) {
          // 换了关联原料：商品自定义单位里引用「旧原料单位」的行先改指向同名单位
          // （新原料同名 > 全局同名），实在没有同名单位才移除，并告知用户
          await _reconcileUnitsAfterIngredientChange(
            widget.product!.id,
            _selectedIngredient!.id,
            _initialIngredientId,
          );
          if (!mounted) return;
        }
      } else {
        createdProduct = await _productRepository.createProduct(
          name: name,
          ingredientId: _selectedIngredient!.id,
          barcode: _barcodes.isNotEmpty ? _barcodes.first : null,
          aliases: _aliases,
          tags: _tags,
          specAmount: hasSpec ? specAmount : null,
          specUnitId: hasSpec ? _specUnitId : null,
        );
        // 编辑同步包装单位换算走编辑分支；新建态由草稿统一落库
        for (final code in _barcodes.skip(1)) {
          await _productRepository.addBarcode(createdProduct.id, code);
        }
        if (_newSpecGroupName.trim().isNotEmpty || _specGroupId != null) {
          await _saveSpecGroupAssignment(createdProduct.id);
        }
      }
      if (!mounted) return;
      if (!_isEdit) {
        // 包装单位换算（袋=1.2kg）→ 单位草稿一行（is_default），随草稿统一落库
        _upsertSpecDraftFromForm();
        // 商品已创建（拿到 id）→ 把自定义单位 / 营养信息草稿一并落库
        if (_draftUnits.isNotEmpty || _draftNutrients.isNotEmpty) {
          await _persistDrafts(createdProduct!.id);
          if (!mounted) return;
        }
        Navigator.of(context).pop(
          ProductFormResult(
            saved: true,
            pending: false,
            message: l10n.productCreated,
            product: createdProduct,
          ),
        );
        return;
      }
      // 我的权重覆盖：开关开 → set；关 → delete（用回全局）。
      // 个人偏好接口失败不阻塞保存，与 web 行为一致。
      try {
        if (_myWeightEnabled) {
          await _productRepository.setMyWeight(
            widget.product!.id,
            _myWeight,
          );
        } else {
          await _productRepository.deleteMyWeight(widget.product!.id);
        }
      } catch (_) {}
      if (!mounted) return;
      // 商品改名后后端会同步改写 product_records.product_name（快照列），
      // 但价格记录列表的客户端状态仍是旧的 → 必须主动重拉，否则要下拉刷新才更新。
      if (name != _initialName) _refreshPriceListAfterRename();
      if (!mounted) return;
      Navigator.of(context).pop(
        ProductFormResult(
          saved: true,
          pending: result!.pending,
          message: result.message,
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        // 后端给得出具体原因（如「条码已存在」）时直接展示，别只剩笼统的
        // 「保存失败，请重试」让用户猜。
        _showError(_serverErrorDetail(error) ?? l10n.commonSaveFailedRetry);
      }
    }
  }

  // ---------- 新增商品时的自定义单位 / 营养信息草稿 ----------

  /// 打开自定义单位草稿页前准备参照数据：全局单位（现拉，失败回退空）+ 关联原料
  /// 的单位与密度（用于继承引用与体积折算）。同一原料只加载一次。
  ///
  /// 只有全部必要数据都加载成功才缓存；失败的部分下次打开重试——
  /// 否则一次网络抖动会让本轮表单永远带不出关联原料的自定义单位。
  Future<void> _ensureDraftUnitReference() async {
    final ingredientId = _selectedIngredient?.id;
    if (_draftUnitsLoaded && _draftReferenceIngredientId == ingredientId) {
      return;
    }
    if (mounted) setState(() => _loadingDraftUnits = true);
    var globals = <GlobalUnitOption>[];
    var inherited = <EntityUnit>[];
    var density = 1000.0;
    var globalsLoaded = false;
    var inheritedLoaded = ingredientId == null;
    try {
      // listGlobalUnits 返回原始 Map（其它调用方只需要类型语义），这里转成下拉用的模型
      final rows = await _entityRepository.listGlobalUnits();
      globals = [for (final row in rows) GlobalUnitOption.fromJson(row)];
      globalsLoaded = true;
    } catch (error, stackTrace) {
      log('ProductFormScreen: 全局单位加载失败',
          name: 'product_form', error: error, stackTrace: stackTrace);
    }
    if (ingredientId != null) {
      try {
        inherited =
            await _entityRepository.listUnits('ingredient', ingredientId);
        inheritedLoaded = true;
      } catch (error, stackTrace) {
        log('ProductFormScreen: 关联原料单位加载失败',
            name: 'product_form', error: error, stackTrace: stackTrace);
      }
      try {
        final densities =
            await _entityRepository.listDensities('ingredient', ingredientId);
        if (densities.isNotEmpty && densities.first.density > 0) {
          density = densities.first.density;
        }
      } catch (error, stackTrace) {
        log('ProductFormScreen: 关联原料密度加载失败',
            name: 'product_form', error: error, stackTrace: stackTrace);
      }
    }
    if (!mounted) return;
    setState(() {
      _globalUnitOptions = globals;
      _inheritedUnits = inherited;
      _draftDensityKgM3 = density;
      _draftUnitsLoaded = globalsLoaded && inheritedLoaded;
      _draftReferenceIngredientId = ingredientId;
      _loadingDraftUnits = false;
    });
  }

  Future<void> _openDraftUnits() async {
    await _ensureDraftUnitReference();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => EntityUnitsDraftScreen(
          initialUnits: _draftUnits,
          inheritedUnits: _inheritedUnits,
          globalUnitOptions: _globalUnitOptions,
          effectiveDensityKgM3: _draftDensityKgM3,
          target: AppLocalizations.of(context).productDraftTargetProduct,
          onChanged: (units) {
            if (!mounted) return;
            setState(() {
              _draftUnits
                ..clear()
                ..addAll(units);
            });
          },
        ),
      ),
    );
  }

  /// 打开营养草稿页：USDA 匹配直写服务端，商品还不存在时必须关掉；
  /// 保存动作只把结果收进草稿（onSave 返回 null → 页面照常返回）。
  Future<void> _openDraftNutrition() async {
    await Navigator.of(context).push<NutritionEditResult>(
      MaterialPageRoute(
        builder: (ctx) => NutritionEditScreen(
          entityType: 'product',
          entityId: 0,
          initialNutrients: _draftNutrients,
          // 草稿基准带回编辑器：否则重开一次就悄悄退回「每 100 g」
          nutrition: NutritionInfo(
            entityId: 0,
            baseQuantity: _draftNutritionBasis.amount,
            baseUnit: _draftNutritionBasis.unit,
            nutrients: _draftNutrients,
          ),
          allowUsda: false,
          onSave: (entries, basis) async {
            _draftNutrients = entries;
            _draftNutritionBasis = basis;
            return null;
          },
          // 拍照识别带回的包装名称：名称栏还空着时预填（用户可改；规格预览随之刷新）
          onScanned: (result) {
            final name = result.productName;
            if (name != null && _nameController.text.trim().isEmpty && mounted) {
              _nameController.text = name;
              setState(() {});
            }
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  /// 商品创建成功后把草稿一并落库，并按结果提示（失败不阻塞商品已保存的事实）。
  ///
  /// 即使勾选了「新建同名原料」，附加数据也写**商品层级**（原料只用于关联与引用）。
  Future<void> _persistDrafts(int productId) async {
    final persister =
        widget.draftPersister ?? EntityDraftPersister(isAdmin: widget.isAdmin);
    final result = await persister.persist(
      entityType: 'product',
      entityId: productId,
      units: _draftUnits,
      nutrients: _draftNutrients,
      basis: _draftNutritionBasis,
    );
    if (!mounted) return;
    _notifyDraftResult(result);
  }

  void _notifyDraftResult(EntityDraftPersistResult result) {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    for (final issue in result.issues) {
      final String text;
      switch (issue.kind) {
        case 'cycle':
          text = l10n.productDraftUnitCycle(issue.names.join(', '));
          break;
        case 'refMissing':
          text = l10n.productDraftUnitRefMissing(issue.names.join(', '));
          break;
        case 'unit':
          text = l10n.productDraftUnitFailed(
            issue.names.isEmpty ? '' : issue.names.first,
            issue.detail,
          );
          break;
        default:
          text = l10n.productDraftNutritionFailed(issue.detail);
      }
      messenger.showSnackBar(SnackBar(content: Text(text)));
    }
    if (result.hasExtras) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.productDraftExtrasSaved(
            l10n.productDraftTargetProduct,
            result.unitsCreated,
            result.nutrientsSaved,
          )),
        ),
      );
    } else if (result.hasPending) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
              l10n.productDraftExtrasPending(l10n.productDraftTargetProduct)),
        ),
      );
    }
  }

  /// 新增态换绑关联原料后调和草稿单位：引用的单位在新原料里不存在时，
  /// 先按名字改指向「新原料的同名单位 / 全局同名单位」，实在没有同名单位才丢弃，
  /// 并提示用户 —— 草稿还没落库，本地改动没有服务端副作用。
  /// 编辑态不在这里处理：那时是服务端数据，必须等保存落地后才能动。
  Future<void> _reconcileDraftUnitsForIngredient(
    int newIngredientId,
    int? previousIngredientId,
  ) async {
    if (_draftUnits.isEmpty) return;
    List<EntityUnit> targetUnits;
    List<GlobalUnitOption> globals;
    var missingRefNames = <int, String>{};
    try {
      targetUnits =
          await _entityRepository.listUnits('ingredient', newIngredientId);
      final rows = await _entityRepository.listGlobalUnits();
      globals = [for (final row in rows) GlobalUnitOption.fromJson(row)];
      missingRefNames = await _unitNamesOfIngredient(previousIngredientId);
    } catch (error, stackTrace) {
      // 读取失败不动数据（宁可留着悬空引用，也不误改用户刚填的草稿）
      log('ProductFormScreen: 换原料后加载单位参照失败',
          name: 'product_form', error: error, stackTrace: stackTrace);
      return;
    }
    final result = reconcileUnitsAfterIngredientChange(
      units: _draftUnits,
      targetIngredientIdsByName: _unitIdsByName(targetUnits),
      globalIdsByName: _globalIdsByName(globals),
      missingRefNames: missingRefNames,
    );
    if (result.retargeted.isEmpty && result.removed.isEmpty) return;
    if (!mounted) return;
    setState(() {
      _draftUnits
        ..clear()
        ..addAll(result.units);
    });
    _notifyIngredientChangeReconcile(result.retargeted, result.removed);
  }

  /// 旧原料的单位 id → 名字（用于给悬空引用找同名单位）。失败返回空表。
  Future<Map<int, String>> _unitNamesOfIngredient(int? ingredientId) async {
    if (ingredientId == null) return {};
    try {
      final units =
          await _entityRepository.listUnits('ingredient', ingredientId);
      return {for (final unit in units) unit.id: unit.unitName};
    } catch (error, stackTrace) {
      log('ProductFormScreen: 加载旧原料单位失败',
          name: 'product_form', error: error, stackTrace: stackTrace);
      return {};
    }
  }

  Map<String, int> _unitIdsByName(List<EntityUnit> units) {
    final map = <String, int>{};
    for (final unit in units) {
      final name = unit.unitName.trim();
      if (name.isNotEmpty) map.putIfAbsent(name, () => unit.id);
    }
    return map;
  }

  Map<String, int> _globalIdsByName(List<GlobalUnitOption> globals) {
    final map = <String, int>{};
    for (final option in globals) {
      final name = option.name.trim();
      if (name.isNotEmpty) map.putIfAbsent(name, () => option.id);
    }
    return map;
  }

  void _notifyIngredientChangeReconcile(
    List<EntityUnit> retargeted,
    List<EntityUnit> removed,
  ) {
    final l10n = AppLocalizations.of(context);
    final parts = <String>[];
    if (retargeted.isNotEmpty) {
      parts.add(l10n.productDanglingUnitsRetargeted(
        retargeted.map((unit) => unit.unitName).join(', '),
      ));
    }
    if (removed.isNotEmpty) {
      parts.add(l10n.productDanglingUnitsRemoved(
        removed.map((unit) => unit.unitName).join(', '),
      ));
    }
    if (parts.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(parts.join(' · '))),
    );
  }

  /// 换绑关联原料后调和商品自定义单位：引用在新原料里不存在时先改指向同名单位
  /// （新原料的同名单位优先，其次全局同名单位），实在没有才删除；普通用户的
  /// 删除/修改走待审。失败只留痕，不阻塞保存流程。
  Future<void> _reconcileUnitsAfterIngredientChange(
    int productId,
    int targetIngredientId,
    int? previousIngredientId,
  ) async {
    List<EntityUnit> productUnits;
    List<EntityUnit> targetUnits;
    List<GlobalUnitOption> globals;
    var missingRefNames = <int, String>{};
    try {
      productUnits = await _entityRepository.listUnits('product', productId);
      targetUnits =
          await _entityRepository.listUnits('ingredient', targetIngredientId);
      final rows = await _entityRepository.listGlobalUnits();
      globals = [for (final row in rows) GlobalUnitOption.fromJson(row)];
      if (previousIngredientId != null &&
          previousIngredientId != targetIngredientId) {
        missingRefNames = await _unitNamesOfIngredient(previousIngredientId);
      }
    } catch (error, stackTrace) {
      log('ProductFormScreen: 换原料后加载商品单位失败',
          name: 'product_form', error: error, stackTrace: stackTrace);
      return;
    }
    final result = reconcileUnitsAfterIngredientChange(
      units: productUnits,
      targetIngredientIdsByName: _unitIdsByName(targetUnits),
      globalIdsByName: _globalIdsByName(globals),
      missingRefNames: missingRefNames,
    );
    if (result.retargeted.isEmpty && result.removed.isEmpty) return;
    var pending = false;
    for (final unit in result.retargeted) {
      try {
        final write = await _entityRepository.updateUnit(
          'product',
          productId,
          unit.id,
          weightUnitId: unit.weightUnitId,
          weightUnitOverrideId: unit.weightUnitOverrideId,
        );
        if (write.pending) pending = true;
      } catch (error, stackTrace) {
        log('ProductFormScreen: 改指向自定义单位失败',
            name: 'product_form', error: error, stackTrace: stackTrace);
      }
    }
    for (final unit in result.removed) {
      try {
        final write =
            await _entityRepository.deleteUnit('product', productId, unit.id);
        if (write.pending) pending = true;
      } catch (error, stackTrace) {
        log('ProductFormScreen: 移除引用失效的自定义单位失败',
            name: 'product_form', error: error, stackTrace: stackTrace);
      }
    }
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final parts = <String>[];
    if (result.retargeted.isNotEmpty) {
      parts.add(l10n.productDanglingUnitsRetargeted(
        result.retargeted.map((unit) => unit.unitName).join(', '),
      ));
    }
    if (result.removed.isNotEmpty) {
      final names = result.removed.map((unit) => unit.unitName).join(', ');
      parts.add(pending
          ? l10n.productDanglingUnitsRemovePending(names)
          : l10n.productDanglingUnitsRemoved(names));
    }
    if (parts.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(parts.join(' · '))),
    );
  }

  /// 改名成功后刷新价格记录列表（商品名快照列已被后端改写）。
  ///
  /// 不 await：列表刷新不该阻塞表单返回；失败只写日志（[loadRecords] 自身已把
  /// API 错误收进 state.error，这里兜底非 Exception 的意外）。
  void _refreshPriceListAfterRename() {
    if (!mounted) return;
    try {
      unawaited(
        ref.read(priceListProvider.notifier).loadRecords().catchError(
          (Object error, StackTrace stackTrace) {
            _logPriceListRefreshFailure(error, stackTrace);
          },
        ),
      );
    } catch (error, stackTrace) {
      _logPriceListRefreshFailure(error, stackTrace);
    }
  }

  void _logPriceListRefreshFailure(Object error, StackTrace stackTrace) {
    log(
      'ProductFormScreen: 改名后刷新价格列表失败',
      name: 'product_form',
      error: error,
      stackTrace: stackTrace,
    );
  }

  Widget _buildIngredientField() {
    final l10n = AppLocalizations.of(context);
    if (widget.fixedIngredient != null && !_isEdit) {
      return InputDecorator(
        decoration: InputDecoration(
          labelText: l10n.productLinkedIngredient,
          border: const OutlineInputBorder(),
        ),
        child: Row(
          children: [
            const Icon(Icons.link, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(widget.fixedIngredient!.name)),
          ],
        ),
      );
    }

    // 下拉带输入的关联原料选择（对齐 price_record_form_screen 商家选择做法）。
    return Autocomplete<Ingredient>(
      textEditingController: _ingredientSearchController,
      focusNode: _ingredientFocusNode,
      optionsBuilder: (textEditingValue) async {
        final query = textEditingValue.text.trim();
        // 当前文本就是已选原料名时不再搜索（避免编辑态预填触发查询）。
        if (query.isEmpty ||
            (_selectedIngredient != null &&
                _selectedIngredient!.name == query)) {
          _cancelPendingIngredientSearch();
          if (_searching) setState(() => _searching = false);
          return const <Ingredient>[];
        }
        return _searchIngredients(query);
      },
      displayStringForOption: (ingredient) => ingredient.name,
      onSelected: (ingredient) {
        final previousIngredientId = _lastSelectedIngredientId;
        _lastSelectedIngredientId = ingredient.id;
        _ingredientSearchController.text = ingredient.name;
        // 吸收输入法在点选后补发的组合态/上屏回声，别让刚选好的原料被清空
        _armIngredientSelectionGuard();
        setState(() {
          _selectedIngredient = ingredient;
          _searching = false;
        });
        unawaited(_loadSpecGroups());
        _scheduleSimilar();
        // 新增态：换原料后草稿里引用「旧原料独有单位」的行要先改指向同名单位，
        // 没有同名单位才去掉（草稿只在本地，改没有服务端副作用；编辑态在保存时做）
        unawaited(_reconcileDraftUnitsForIngredient(
          ingredient.id,
          previousIngredientId,
        ));
        // 选中即释放焦点：SDK 在重新获得焦点且 options 非空时会直接把面板
        // 重新弹出（不重跑 optionsBuilder），本页有条码扫码，进出扫码页焦点
        // 恢复就会重现旧搜索结果（同 price_record_form 商家下拉的处理）。
        FocusManager.instance.primaryFocus?.unfocus();
      },
      optionsViewBuilder: (ctx, onSelected, options) {
        return Align(
          alignment: AlignmentDirectional.topStart,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final ingredient = options.elementAt(index);
                  return ListTile(
                    dense: true,
                    title: Text(ingredient.name),
                    onTap: () => onSelected(ingredient),
                  );
                },
              ),
            ),
          ),
        );
      },
      fieldViewBuilder: (ctx, controller, focusNode, onFieldSubmitted) {
        return TextField(
          controller: controller,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: _isEdit
                ? l10n.productLinkedIngredient
                : l10n.productSearchIngredient,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searching
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => onFieldSubmitted(),
          onChanged: (value) {
            // 文本被改动后不再信任原选择；要保留必须重新点选。
            // 两个例外（防输入法回声把刚选好的原料静默清空）：
            // 1. 组合态未上屏的文本不动选择，上屏后自然走到下面的判定；
            // 2. 点选后的保护窗口期内忽略（见 _armIngredientSelectionGuard）。
            if (_ingredientSearchController.value.composing !=
                TextRange.empty) {
              return;
            }
            if (_ignoreIngredientTextChanges) return;
            if (_selectedIngredient != null &&
                _selectedIngredient!.name != value.trim()) {
              setState(() => _selectedIngredient = null);
            }
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final savePosition = ref.watch(saveButtonPositionProvider);
    return FormExitGuard(
      enabled: !_isEdit && !_saving && !_loading,
      isDirty: () => _hasUnsavedInput,
      child: Stack(
        children: [
          Scaffold(
            appBar: ShellAppBar(
              title: Text(
                _isEdit ? l10n.productEditTitle : l10n.productAddTitle,
              ),
              actions: [
                ...saveAppBarActions(
                  context: context,
                  position: savePosition,
                  onSave: _saving ? null : _save,
                  label: _saving ? l10n.commonSaving : l10n.commonSave,
                ),
              ],
            ),
            bottomNavigationBar: saveBottomBar(
              context: context,
              position: savePosition,
              onSave: _saving ? null : _save,
              label: _saving ? l10n.commonSaving : l10n.commonSave,
            ),
            body: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      TextFormField(
                        controller: _nameController,
                        initialValue: null,
                        onChanged: (_) {
                          _scheduleSimilar();
                          // 名称变化 → 规格建议 chips 刷新
                          setState(() {});
                        },
                        decoration: InputDecoration(
                          labelText: l10n.productName,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_specSuggestions.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final s in _specSuggestions)
                                ActionChip(
                                  label: Text(l10n.productSpecAdopt(
                                      _specAmountText(s.amount), s.unit)),
                                  onPressed: () => _adoptSpec(s),
                                ),
                            ],
                          ),
                        ),
                      DropdownButtonFormField<int?>(
                        initialValue: _specPackageUnitId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.productSpecPackageUnit,
                          helperText: l10n.productSpecHint,
                          border: const OutlineInputBorder(),
                        ),
                        items: [
                          DropdownMenuItem<int?>(
                            value: null,
                            child: Text(l10n.productSpecUnitNone),
                          ),
                          for (final u in _packUnits)
                            DropdownMenuItem<int?>(
                              value: u.id,
                              child: Text(u.name),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _specPackageUnitId = value),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _specAmountController,
                              initialValue: null,
                              keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true),
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: l10n.productSpecAmount,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 3,
                            child: DropdownButtonFormField<int?>(
                              initialValue: _specUnitId,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: l10n.productSpecUnit,
                                border: const OutlineInputBorder(),
                              ),
                              items: [
                                DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text(l10n.productSpecUnitNone),
                                ),
                                for (final u in _specUnits)
                                  DropdownMenuItem<int?>(
                                    value: u.id,
                                    child: Text(u.name),
                                  ),
                              ],
                              onChanged: (value) =>
                                  setState(() => _specUnitId = value),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (!_createNewIngredient) _buildIngredientField(),
                      const SizedBox(height: 16),
                      // 编辑态换绑原料走上面的搜索下拉；「新增对应原料」只在新增态有意义。
                      if (!_isEdit) ...[
                        SwitchListTile(
                          title: Text(l10n.productCreateSameName),
                          subtitle: Text(l10n.productCreateSameNameHint),
                          value: _createNewIngredient,
                          onChanged: _saving ? null : _setCreateNewIngredient,
                          contentPadding: EdgeInsets.zero,
                        ),
                        if (_createNewIngredient) ...[
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _newIngredientNameController,
                            initialValue: null,
                            decoration: InputDecoration(
                              labelText: l10n.ingredientName,
                              hintText: l10n.productNewIngredientNameHint,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildNewIngredientCategoryField(),
                          const SizedBox(height: 16),
                          AliasTagsField(
                            label: l10n.ingredientAliases,
                            initialTags: _newIngredientAliases,
                            onTagsChanged: (aliases) =>
                                _newIngredientAliases = aliases,
                          ),
                        ],
                      ],
                      if (!_createNewIngredient) ...[
                        const SizedBox(height: 8),
                        DropdownButtonFormField<int?>(
                          initialValue: _specGroupId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: l10n.productSpecGroup,
                            helperText: l10n.productSpecGroupHint,
                            border: const OutlineInputBorder(),
                          ),
                          items: [
                            DropdownMenuItem<int?>(
                              value: null,
                              child: Text(l10n.productSpecGroupNone),
                            ),
                            for (final group in _specGroups)
                              DropdownMenuItem<int?>(
                                value: group['id'] as int?,
                                child: Text((group['name'] ?? '').toString()),
                              ),
                          ],
                          onChanged: (value) => setState(() {
                            _specGroupId = value;
                            if (value != null) _newSpecGroupName = '';
                          }),
                        ),
                        if (_specGroupId == null) ...[
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _newSpecGroupNameController,
                            decoration: InputDecoration(
                              labelText: l10n.productSpecGroupNew,
                              border: const OutlineInputBorder(),
                            ),
                            onChanged: (value) => _newSpecGroupName = value,
                          ),
                        ],
                      ],
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _barcodeController,
                        initialValue: null,
                        onFieldSubmitted: (_) => _addBarcode(),
                        // 重建以同步「追加条码」按钮：手输的条码还没归属时按钮才显示
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: l10n.productBarcode,
                          border: const OutlineInputBorder(),
                          suffixIcon: _barcodeLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : IconButton(
                                  tooltip: l10n.productScanBarcode,
                                  icon: const Icon(Icons.barcode_reader),
                                  onPressed: _scanBarcode,
                                ),
                        ),
                      ),
                      if (_barcodes.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (var i = 0; i < _barcodes.length; i++)
                              InputChip(
                                label: Text(_barcodes[i]),
                                onDeleted: () => setState(() => _barcodes.removeAt(i)),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      AliasTagsField(
                        label: l10n.ingredientAliases,
                        initialTags: _aliases,
                        onTagsChanged: (aliases) => _aliases = aliases,
                      ),
                      if (!_isEdit) ...[
                        const SizedBox(height: 16),
                        // 自定义单位 / 营养信息：在这里先填好，保存商品时一并保存
                        Card(
                          margin: EdgeInsets.zero,
                          child: Column(
                            children: [
                              ListTile(
                                leading: const Icon(Icons.straighten),
                                title: Text(_draftUnits.isEmpty
                                    ? l10n.productDraftUnitsButton
                                    : l10n.productDraftUnitsButtonCount(
                                        _draftUnits.length)),
                                subtitle: Text(l10n.productDraftSavedTogether(
                                    l10n.productDraftTargetProduct)),
                                trailing: _loadingDraftUnits
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      )
                                    : const Icon(Icons.chevron_right),
                                onTap: _saving ? null : _openDraftUnits,
                              ),
                              const Divider(height: 1),
                              ListTile(
                                leading: const Icon(Icons.food_bank_outlined),
                                title: Text(_draftNutrientCount == 0
                                    ? l10n.productDraftNutritionButton
                                    : l10n.productDraftNutritionButtonCount(
                                        _draftNutrientCount)),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: _saving ? null : _openDraftNutrition,
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (_isEdit) ...[
                        const SizedBox(height: 16),
                        AliasTagsField(
                          label: l10n.productTags,
                          initialTags: _tags,
                          onTagsChanged: (tags) => _tags = tags,
                        ),
                        const SizedBox(height: 8),
                        // 我的权重覆盖：开关 + 滑块（所有人可设，仅影响自己）
                        SwitchListTile(
                          title: Text(l10n.productMyWeightOverride),
                          subtitle: Text(
                              l10n.productMyWeightGlobalDefault(_globalWeight)),
                          value: _myWeightEnabled,
                          onChanged: (v) =>
                              setState(() => _myWeightEnabled = v),
                          contentPadding: EdgeInsets.zero,
                        ),
                        if (_myWeightEnabled)
                          Row(
                            children: [
                              Expanded(
                                child: Slider(
                                  value: _myWeight.toDouble(),
                                  min: 0,
                                  max: 100,
                                  divisions: 100,
                                  label: '$_myWeight',
                                  onChanged: (v) =>
                                      setState(() => _myWeight = v.round()),
                                ),
                              ),
                              SizedBox(
                                width: 40,
                                child: Text(
                                  '$_myWeight',
                                  textAlign: TextAlign.end,
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                            ],
                          ),
                      ],
                      const SizedBox(height: 16),
                      if (_similarProducts.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(l10n.productSimilarTitle,
                            style: Theme.of(context).textTheme.labelLarge),
                        const SizedBox(height: 8),
                        Card(
                          margin: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (final item in _similarProducts.take(5))
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        (item['name'] ?? '').toString(),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                      ),
                                      if ((item['spec_group_name'] ??
                                                  item['ingredient_name'] ??
                                                  '')
                                              .toString()
                                              .isNotEmpty)
                                        Text(
                                          (item['spec_group_name'] ??
                                                  item['ingredient_name'] ??
                                                  '')
                                              .toString(),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 4,
                                        runSpacing: 4,
                                        children: [
                                          if (_pendingBarcodes().isNotEmpty)
                                            TextButton(
                                              onPressed: _appendingBarcode
                                                  ? null
                                                  : () => _appendBarcodeToSuggestion(
                                                      item),
                                              child: Text(l10n
                                                  .productSimilarAppendBarcode),
                                            ),
                                          TextButton(
                                            onPressed: () =>
                                                _applyJoinGroup(item),
                                            child: Text(
                                                l10n.productSimilarJoinGroup),
                                          ),
                                          if (_isEdit)
                                            TextButton(
                                              onPressed: () =>
                                                  _mergeIntoSuggestion(item),
                                              child: Text(
                                                  l10n.productSimilarMerge),
                                            ),
                                          TextButton(
                                            onPressed: () => context
                                                .push('/products/${item['id']}'),
                                            child: Text(l10n.productSimilarOpen),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
          if (_barcodeLoading)
            LoadingOverlay(message: l10n.productLookupLoading),
        ],
      ),
    );
  }
}

/// 建规格组的名称对话框：预填名称可改；重名等错误留在框内，改名后可直接重试。
///
/// 独立 StatefulWidget：controller 在自身 dispose 里释放——pop 的退场动画期间
/// TextField 还会重建，不能在 showDialog 返回后立刻 dispose。
class _SpecGroupNameDialog extends StatefulWidget {
  final String title;
  final String hintText;
  final String initialName;
  final String nameLabel;
  final String cancelLabel;
  final String confirmLabel;
  final String fallbackError;
  final Future<Map<String, dynamic>> Function(String name) create;

  const _SpecGroupNameDialog({
    required this.title,
    required this.hintText,
    required this.initialName,
    required this.nameLabel,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.fallbackError,
    required this.create,
  });

  @override
  State<_SpecGroupNameDialog> createState() => _SpecGroupNameDialogState();
}

class _SpecGroupNameDialogState extends State<_SpecGroupNameDialog> {
  late final TextEditingController _nameController =
      TextEditingController(text: widget.initialName);
  bool _creating = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _creating) return;
    setState(() => _creating = true);
    try {
      final created = await widget.create(name);
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _creating = false;
        _error =
            _ProductFormScreenState._serverErrorDetail(e) ?? widget.fallbackError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.hintText),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            autofocus: true,
            decoration: InputDecoration(
              labelText: widget.nameLabel,
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
            // 重建以同步「确定」的可用状态，并清掉上一轮的错误提示
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _confirm(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _creating
              ? null
              : () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: _creating || _nameController.text.trim().isEmpty
              ? null
              : _confirm,
          child: _creating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
