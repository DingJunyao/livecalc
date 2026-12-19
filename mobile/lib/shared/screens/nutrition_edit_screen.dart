import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/i18n/app_formatters.dart';
import '../../core/layout/shell_app_bar.dart';
import '../../features/nutrition/models/nutrition_label_scan.dart';
import '../../features/nutrition/models/usda_models.dart';
import '../../features/nutrition/repositories/nutrition_label_scan_repository.dart';
import '../../features/nutrition/repositories/usda_repository.dart';
import '../../features/nutrition/widgets/nutrition_label_scan_button.dart';
import '../../l10n/app_localizations.dart';
import '../models/nutrition.dart';
import '../utils/entity_unit_names.dart';
import '../utils/nutrition_basis.dart';
import '../utils/nutrition_label_scan.dart';
import '../widgets/directional_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../widgets/save_action_button.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/profile/providers/save_button_position_provider.dart';

class NutritionEditResult {
  final bool saved;
  final bool pending;
  final bool clear;

  const NutritionEditResult({
    this.saved = false,
    this.pending = false,
    this.clear = false,
  });
}

class NutritionEditArguments {
  final String entityType;
  final int entityId;
  final String? entityName;
  final NutritionInfo? nutrition;
  final bool allowClear;
  final Future<void> Function()? onRefresh;
  final Future<Object?> Function(List<NutrientEntry>, NutritionBasis) onSave;
  final Future<Object?> Function()? onClear;

  const NutritionEditArguments({
    required this.entityType,
    required this.entityId,
    this.entityName,
    this.nutrition,
    this.allowClear = false,
    this.onRefresh,
    required this.onSave,
    this.onClear,
  });
}

class NutritionEditScreen extends ConsumerStatefulWidget {
  final String entityType;
  final int entityId;
  final String? entityName;
  final NutritionInfo? nutrition;
  final List<NutrientEntry> initialNutrients;
  final bool allowClear;

  /// 是否允许切到 USDA 匹配：USDA 匹配直接写服务端，草稿（商品还没创建）时必须关掉。
  final bool allowUsda;
  final Future<void> Function()? onRefresh;
  final Future<Object?> Function(List<NutrientEntry>, NutritionBasis)? onSave;
  final Future<Object?> Function()? onClear;
  final UsdaRepository? usdaRepository;

  /// 基准单位的可注入取数缝（测试用）：缺省走 /units/ + 本实体自定义单位。
  final Future<List<String>> Function()? basisUnitsLoader;

  /// 拍照读营养成分表（测试注入缝）：缺省使用真实仓库与系统取图。
  final NutritionLabelScanRepository? scanRepository;
  final ScanImageLoader? scanImageLoader;

  /// 识别完成回调：草稿态表单可据此用包装名称预填实体名。
  final ValueChanged<NutritionLabelScanResult>? onScanned;

  const NutritionEditScreen({
    super.key,
    this.entityType = 'ingredient',
    this.entityId = 0,
    this.entityName,
    this.nutrition,
    this.initialNutrients = const [],
    this.allowClear = false,
    this.allowUsda = true,
    this.onRefresh,
    this.onSave,
    this.onClear,
    this.usdaRepository,
    this.basisUnitsLoader,
    this.scanRepository,
    this.scanImageLoader,
    this.onScanned,
  });

  @override
  ConsumerState<NutritionEditScreen> createState() =>
      _NutritionEditScreenState();
}

class _NutritionEditScreenState extends ConsumerState<NutritionEditScreen> {
  final _rows = <_NutritionEditRow>[];
  final _searchController = TextEditingController();
  final _usdaRepo = UsdaRepository();
  Timer? _debounce;
  int _searchSequence = 0;
  List<UsdaFood> _results = const [];
  UsdaFood? _selected;
  bool _searching = false;
  bool _saving = false;
  bool _usdaMode = false;

  /// 用户能量单位偏好（kcal | kJ）：新建能量行 / 下拉选「能量」时跟随。
  String? _energyUnit;

  /// 营养基准（「每 X 单位」）：默认 100 g，可改成包装标签上的量/单位
  /// （单位候选含本实体可折算的自定义单位）。
  NutritionBasis _basis = const NutritionBasis();
  final _basisAmountController = TextEditingController(
    text: formatBasisAmount(kDefaultNutritionBasisAmount),
  );
  List<String> _basisUnits = const ['g', 'mL'];

  /// 进入编辑时是否已有营养数据：空保存时「不记录」还是「至少填一项」看它
  bool _hadNutritionData = false;

  @override
  void initState() {
    super.initState();
    final initialNutrients = widget.initialNutrients.isNotEmpty
        ? widget.initialNutrients
        : widget.nutrition?.nutrients ?? const <NutrientEntry>[];
    _rows.addAll([
      for (final nutrient in initialNutrients) _NutritionEditRow.from(nutrient),
    ]);
    // 没有任何营养数据：预填营养成分表常见七项（能量随用户能量单位偏好、
    // 蛋白质 / 脂肪 / 饱和脂肪 / 碳水化合物 / 糖 g、钠 mg）。用户只是点进
    // 来看看的话，保存时不会写任何数据。
    _energyUnit = ref.read(authProvider).user?.unitPreferences?.energyUnit;
    if (_rows.isEmpty) {
      for (final label in kDefaultNutrientLabels) {
        final unit = defaultNutrientUnit(label, energyUnit: _energyUnit);
        _rows.add(_NutritionEditRow(
          label: label,
          unit: unit,
          units: _unitsFor(label, unit),
        ));
      }
    }
    // 显式 0 也是有效记录（与「没填」区分）
    _hadNutritionData = _rows.any((row) => row.value != null);
    _basis = widget.nutrition == null
        ? const NutritionBasis()
        : NutritionBasis(
            amount: normalizeBasisAmount(widget.nutrition!.baseQuantity),
            unit: normalizeBasisUnit(widget.nutrition!.baseUnit),
          );
    _basisAmountController.text = formatBasisAmount(_basis.amount);
    _loadBasisUnits();
    _searchController.addListener(_onSearchChanged);
  }

  Future<void> _loadBasisUnits() async {
    // 实体还不存在（新增商品/原料的草稿态，entityId=0）：没有自定义单位可列，
    // 也不必为此打网络（返回 g/mL 常量即可）。
    if (widget.entityId <= 0 && widget.basisUnitsLoader == null) return;
    List<String> units;
    try {
      units = await (widget.basisUnitsLoader?.call() ??
          loadNutritionBasisUnitNames(
            entityType: widget.entityType,
            entityId: widget.entityId,
          ));
    } catch (_) {
      units = const [];
    }
    if (!mounted) return;
    setState(() {
      _basisUnits = withCurrentBasisUnit(
        units.isEmpty ? const ['g', 'mL'] : units,
        _basis.unit,
      );
    });
  }

  NutritionBasis get _currentBasis => NutritionBasis(
        amount: normalizeBasisAmount(_basisAmountController.text),
        unit: normalizeBasisUnit(_basis.unit),
      );

  @override
  void dispose() {
    _debounce?.cancel();
    _basisAmountController.dispose();
    _searchController.dispose();
    for (final row in _rows) {
      row.controller.dispose();
    }
    super.dispose();
  }

  void _addRow() {
    _rows.add(_NutritionEditRow());
  }

  void _removeRow(int index) {
    _rows[index].controller.dispose();
    _rows.removeAt(index);
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _searchUsda);
  }

  Future<void> _searchUsda() async {
    final query = _searchController.text.trim();
    final searchSequence = ++_searchSequence;
    if (query.isEmpty) {
      setState(() {
        _results = const [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    try {
      final results = await (widget.usdaRepository ?? _usdaRepo).search(query);
      if (mounted && searchSequence == _searchSequence) {
        setState(() {
          _results = results;
          _selected = null;
          _searching = false;
        });
      }
    } on Exception {
      if (mounted && searchSequence == _searchSequence) {
        setState(() => _searching = false);
      }
    }
  }

  Future<void> _pickFood(UsdaFood food) async {
    setState(() => _searching = true);
    try {
      final detail =
          await (widget.usdaRepository ?? _usdaRepo).getFood(food.fdcId);
      if (mounted) setState(() => _selected = detail);
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).nutritionUsdaLoadFailed),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _confirmUsdaMatch() async {
    final food = _selected;
    if (food == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(context).nutritionConfirmMatch),
        content: Text(
          AppLocalizations.of(context).nutritionConfirmMatchDescription,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppLocalizations.of(ctx).commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppLocalizations.of(ctx).nutritionConfirmWrite),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _runMutation(() async {
      return (widget.usdaRepository ?? _usdaRepo).match(
        entityType: widget.entityType,
        entityId: widget.entityId,
        fdcId: food.fdcId,
      );
    }, onRefresh: widget.onRefresh);
  }

  Future<void> _saveManual() async {
    final entries = <NutrientEntry>[];
    for (final row in _rows) {
      final value = row.value;
      // 显式 0 是有效记录（「没有记录」≠「记录为 0」），只过滤未填/负数
      if (row.label.isEmpty || value == null || value < 0) continue;
      entries.add(NutrientEntry(
        key: row.label,
        label: row.label,
        value: value,
        unit: row.unit,
        originalKey: row.originalKey,
      ));
    }
    if (entries.isEmpty) {
      if (!_hadNutritionData) {
        // 只是点开编辑器、默认行一个字没填：不记录，也不提示「至少填一项」
        Navigator.of(context).pop(const NutritionEditResult());
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).nutritionAtLeastOne),
        ),
      );
      return;
    }
    final basis = _currentBasis;
    await _runMutation(() async => await widget.onSave?.call(entries, basis));
  }

  /// 拍照识别结果替换当前行与基准（只改表单，保存仍走 _saveManual）。
  void _applyScan(NutritionLabelScanResult result) {
    if (result.nutrients.isEmpty) return;
    setState(() {
      for (final row in _rows) {
        row.controller.dispose();
      }
      _rows.clear();
      for (final item in result.nutrients) {
        final label = item.name;
        final unit = normalizeScanUnit(item.unit);
        final allowed = _unitsFor(label, unit);
        final fitted = coerceScannedUnit(item.value, unit, allowed);
        // 折不到候选单位（如 IU）：把标签上的单位补进候选，原样录入
        final units = fitted.allowed
            ? allowed.toSet().toList()
            : <String>[
                fitted.unit,
                ...allowed.where((candidate) => candidate != fitted.unit),
              ];
        final row = _NutritionEditRow(
          label: label,
          unit: fitted.unit,
          units: units,
        );
        row.controller.text = _formatAmount(fitted.value);
        _rows.add(row);
      }
      _basis = NutritionBasis(
        amount: normalizeBasisAmount(result.basis.amount),
        unit: normalizeBasisUnit(result.basis.unit),
      );
      _basisAmountController.text = formatBasisAmount(_basis.amount);
      _basisUnits = withCurrentBasisUnit(_basisUnits, _basis.unit);
    });
    widget.onScanned?.call(result);
  }

  Future<void> _clearCustom() async {
    await _runMutation(
      () async => await widget.onClear?.call(),
      clear: true,
    );
  }

  Future<void> _runMutation(
    Future<Object?> Function() action, {
    bool clear = false,
    Future<void> Function()? onRefresh,
  }) async {
    setState(() => _saving = true);
    try {
      final response = await action();
      if (!mounted) return;
      var pending = false;
      var message = '';
      if (response is MutationReviewResult) {
        pending = response.pending;
        message = response.message;
      }
      await onRefresh?.call();
      if (!mounted) return;
      if (pending) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              message.isEmpty
                  ? AppLocalizations.of(context).commonSubmittedPendingReview
                  : message,
            ),
          ),
        );
        Navigator.of(context)
            .pop(const NutritionEditResult(saved: true, pending: true));
        return;
      }
      if (!mounted) return;
      Navigator.of(context).pop(NutritionEditResult(saved: true, clear: clear));
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).commonSaveFailedRetry,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final savePosition = ref.watch(saveButtonPositionProvider);
    final saveLabel = _usdaMode ? l10n.nutritionConfirmMatch : l10n.commonSave;
    return Scaffold(
      appBar: ShellAppBar(
        // 标题固定为「编辑营养成分」：实体名和「清空自定义」放不下标题区
        // （en/ar 文案 + 动态名会把标题挤没），分别移到 body 顶部与底部。
        title: Text(l10n.nutritionEditTitle),
        actions: [
          ...saveAppBarActions(
            context: context,
            position: savePosition,
            onSave:
                _saving ? null : (_usdaMode ? _confirmUsdaMatch : _saveManual),
            label: _saving ? l10n.commonSaving : saveLabel,
          ),
        ],
      ),
      bottomNavigationBar: saveBottomBar(
        context: context,
        position: savePosition,
        onSave: _saving ? null : (_usdaMode ? _confirmUsdaMatch : _saveManual),
        label: _saving ? l10n.commonSaving : saveLabel,
      ),
      body: Column(
        children: [
          if (widget.entityName != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  widget.entityName!,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          if (widget.allowUsda)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                      value: false, label: Text(l10n.nutritionManualEdit)),
                  const ButtonSegment(value: true, label: Text('USDA')),
                ],
                selected: {_usdaMode},
                onSelectionChanged: (values) =>
                    setState(() => _usdaMode = values.first),
              ),
            ),
          Expanded(
            child: _usdaMode ? _buildUsdaPane(theme) : _buildManualPane(theme),
          ),
        ],
      ),
    );
  }

  Widget _buildManualPane(ThemeData theme) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 营养基准：「每 X 单位」按包装标签填，避免用户心算折成 100 g
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: Text(l10n.nutritionBasis)),
            SizedBox(
              width: 96,
              child: TextField(
                controller: _basisAmountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.end,
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 120,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _basis.unit,
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final unit in _basisUnits.toSet())
                    DropdownMenuItem(value: unit, child: Text(unit)),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _basis = NutritionBasis(
                        amount:
                            normalizeBasisAmount(_basisAmountController.text),
                        unit: value,
                      ));
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          l10n.nutritionBasisHint,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.outline),
        ),
        const SizedBox(height: 12),
        NutritionLabelScanButton(
          repository: widget.scanRepository,
          imageLoader: widget.scanImageLoader,
          onScanned: _applyScan,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: Text(l10n.nutritionNutrient)),
            SizedBox(width: 96, child: Text(l10n.nutritionQuantity)),
            SizedBox(width: 88, child: Text(l10n.nutritionUnit)),
            const SizedBox(width: 40),
          ],
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _rows.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _NutritionEditorRow(
              // 按行对象建 key：拍照识别整批替换行 / 删除中间行后，行内下拉
              // （initialValue）必须随新行重建，否则仍显示旧标签与旧单位
              key: ObjectKey(_rows[i]),
              row: _rows[i],
              energyUnit: _energyUnit,
              onDelete:
                  _rows.length > 1 ? () => setState(() => _removeRow(i)) : null,
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => setState(() => _addRow()),
            icon: const Icon(Icons.add),
            label: Text(l10n.nutritionAddNutrient),
          ),
        ),
        // 「清空自定义」是低频危险操作，放表单底部；放 AppBar 会把
        // en/ar 标题挤到只剩几十像素。
        if (widget.allowClear)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: _saving ? null : _clearCustom,
              icon: const Icon(Icons.delete_outline),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              label: Text(l10n.nutritionClearCustom),
            ),
          ),
      ],
    );
  }

  Widget _buildUsdaPane(ThemeData theme) {
    final l10n = AppLocalizations.of(context);
    final selected = _selected;
    if (selected != null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => setState(() => _selected = null),
              icon: Icon(DirectionalIcons.backArrow(context)),
              label: Text(l10n.nutritionBackToList),
            ),
          ),
          Text(
            selected.displayName,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (selected.description != selected.displayName)
            Text(
              selected.description,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.outline),
            ),
          const SizedBox(height: 12),
          for (final nutrient in selected.nutrients)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(child: Text(nutrient.displayName)),
                  Text(
                      '${_formatDisplayAmount(nutrient.amount)} ${nutrient.unit}'),
                ],
              ),
            ),
        ],
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _searchUsda(),
            decoration: InputDecoration(
              labelText: l10n.nutritionSearchLabel,
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        if (_searching) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: _results.isEmpty
              ? Center(
                  child: Text(
                    l10n.nutritionUsdaSearchPrompt,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.outline),
                  ),
                )
              : ListView.builder(
                  itemCount: _results.length,
                  itemBuilder: (context, index) {
                    final food = _results[index];
                    return ListTile(
                      title: Text(food.displayName),
                      subtitle: Text(
                        l10n.nutritionUsdaResultDetail(
                          food.description,
                          food.dataType,
                          formatNumber(food.nutrientCount),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => _pickFood(food),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _NutritionEditRow {
  final TextEditingController controller;
  String label;
  String unit;
  String? originalKey;
  List<String> units;

  _NutritionEditRow({
    TextEditingController? controller,
    this.label = '',
    this.unit = 'g',
    this.originalKey,
    this.units = const ['g', 'mg', 'µg'],
  }) : controller = controller ?? TextEditingController();

  factory _NutritionEditRow.from(NutrientEntry entry) {
    return _NutritionEditRow(
      controller: TextEditingController(text: _formatAmount(entry.value)),
      label: entry.label,
      unit: entry.unit.isEmpty ? 'g' : entry.unit,
      originalKey: entry.originalKey,
      units: _unitsFor(entry.label, entry.unit),
    );
  }

  double? get value => double.tryParse(controller.text.trim());
}

/// 营养素目录（与 web `BASE_DEFS` 同口径全量；默认七项始终置顶，
/// 新建行从下拉补别的营养素）。
///
/// 单位候选顺序即默认顺序：除能量（随偏好）、蛋白质/脂肪/饱和脂肪/
/// 反式脂肪/碳水化合物/糖/膳食纤维（g）外，其余营养素默认 mg。
const _nutrientOptions = <({String label, List<String> units})>[
  // 默认七项（与 kDefaultNutrientLabels 同序）
  (label: '能量', units: ['kcal', 'kJ']),
  (label: '蛋白质', units: ['g', 'mg']),
  (label: '脂肪', units: ['g', 'mg']),
  (label: '饱和脂肪', units: ['g', 'mg']),
  (label: '碳水化合物', units: ['g', 'mg']),
  (label: '糖', units: ['g', 'mg']),
  (label: '钠', units: ['mg', 'g']),
  (label: '钾', units: ['mg', 'g']),
  // 其余按 web 定义表顺序
  (label: '膳食纤维', units: ['g']),
  (label: '钙', units: ['mg', 'g']),
  (label: '铁', units: ['mg', 'g']),
  (label: '锌', units: ['mg', 'g']),
  (label: '磷', units: ['mg', 'g']),
  (label: '镁', units: ['mg', 'g']),
  (label: '铜', units: ['mg', 'g']),
  (label: '锰', units: ['mg', 'g']),
  (label: '硒', units: ['mg', 'g']),
  (label: '维生素A', units: ['mg', 'µg']),
  (label: '维生素C', units: ['mg', 'g']),
  (label: '维生素B1', units: ['mg']),
  (label: '维生素B2', units: ['mg']),
  (label: '维生素B6', units: ['mg']),
  (label: '维生素B12', units: ['mg', 'µg']),
  (label: '维生素D', units: ['mg', 'µg']),
  (label: '维生素E', units: ['mg']),
  (label: '维生素K', units: ['mg', 'µg']),
  (label: '叶酸', units: ['mg', 'µg']),
  (label: '烟酸', units: ['mg']),
  (label: '胆固醇', units: ['mg', 'g']),
  (label: '单不饱和脂肪', units: ['mg', 'g']),
  (label: '多不饱和脂肪', units: ['mg', 'g']),
  (label: '反式脂肪', units: ['g', 'mg']),
];

String _nutrientDisplayLabel(String label, AppLocalizations l10n) {
  return switch (label) {
    '能量' => l10n.nutritionNutrientEnergy,
    '蛋白质' => l10n.nutritionNutrientProtein,
    '脂肪' => l10n.nutritionNutrientFat,
    '碳水化合物' => l10n.nutritionNutrientCarbohydrate,
    '膳食纤维' => l10n.nutritionNutrientDietaryFiber,
    '钠' => l10n.nutritionNutrientSodium,
    '钾' => l10n.nutritionNutrientPotassium,
    '钙' => l10n.nutritionNutrientCalcium,
    '铁' => l10n.nutritionNutrientIron,
    '锌' => l10n.nutritionNutrientZinc,
    '磷' => l10n.nutritionNutrientPhosphorus,
    '镁' => l10n.nutritionNutrientMagnesium,
    '维生素A' => l10n.nutritionNutrientVitaminA,
    '维生素C' => l10n.nutritionNutrientVitaminC,
    '维生素B1' => l10n.nutritionNutrientVitaminB1,
    '维生素B2' => l10n.nutritionNutrientVitaminB2,
    '维生素B6' => l10n.nutritionNutrientVitaminB6,
    '维生素B12' => l10n.nutritionNutrientVitaminB12,
    '维生素D' => l10n.nutritionNutrientVitaminD,
    '维生素E' => l10n.nutritionNutrientVitaminE,
    '维生素K' => l10n.nutritionNutrientVitaminK,
    '叶酸' => l10n.nutritionNutrientFolate,
    '烟酸' => l10n.nutritionNutrientNiacin,
    '胆固醇' => l10n.nutritionNutrientCholesterol,
    '饱和脂肪' => l10n.nutritionNutrientSaturatedFat,
    '糖' => l10n.nutritionNutrientSugar,
    '反式脂肪' => l10n.nutritionNutrientTransFat,
    '单不饱和脂肪' => l10n.nutritionNutrientMonounsaturatedFat,
    '多不饱和脂肪' => l10n.nutritionNutrientPolyunsaturatedFat,
    '铜' => l10n.nutritionNutrientCopper,
    '锰' => l10n.nutritionNutrientManganese,
    '硒' => l10n.nutritionNutrientSelenium,
    _ => label,
  };
}

List<String> _unitsFor(String label, String currentUnit) {
  for (final option in _nutrientOptions) {
    if (option.label == label) return option.units;
  }
  return [if (currentUnit.isNotEmpty) currentUnit, 'g', 'mg', 'µg'];
}

String _formatAmount(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(2);
}

String _formatDisplayAmount(double value) => formatQuantity(value);

class _NutritionEditorRow extends StatefulWidget {
  final _NutritionEditRow row;

  /// 用户能量单位偏好：下拉选「能量」时默认单位跟随（kcal | kJ）。
  final String? energyUnit;
  final VoidCallback? onDelete;

  const _NutritionEditorRow({
    super.key,
    required this.row,
    this.energyUnit,
    this.onDelete,
  });

  @override
  State<_NutritionEditorRow> createState() => _NutritionEditorRowState();
}

class _NutritionEditorRowState extends State<_NutritionEditorRow> {
  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final l10n = AppLocalizations.of(context);
    final options = [
      ..._nutrientOptions,
      if (row.label.isNotEmpty &&
          !_nutrientOptions.any((option) => option.label == row.label))
        (label: row.label, units: row.units),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: row.label.isEmpty ? null : row.label,
          decoration: InputDecoration(
            labelText: l10n.nutritionNutrient,
            isDense: true,
            border: const OutlineInputBorder(),
          ),
          selectedItemBuilder: (context) => [
            for (final option in options)
              Text(_nutrientDisplayLabel(option.label, l10n)),
          ],
          items: [
            for (final option in options)
              DropdownMenuItem(
                value: option.label,
                child: Text(_nutrientDisplayLabel(option.label, l10n)),
              ),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              final wasEmpty = row.label.isEmpty;
              row.label = value;
              row.units = _unitsFor(value, row.unit);
              // 空行选营养素 = 新建：用该营养素的默认单位（除 8 项外均为 mg）；
              // 已有行换营养素时，旧单位仍可用就保留，避免静默改变已填数值的量纲。
              if (wasEmpty || !row.units.contains(row.unit)) {
                row.unit = defaultNutrientUnit(
                  value,
                  energyUnit: widget.energyUnit,
                );
              }
            });
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: row.controller,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.end,
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: row.unit,
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final unit in row.units.toSet())
                    DropdownMenuItem(value: unit, child: Text(unit)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => row.unit = value);
                },
              ),
            ),
            IconButton(
              onPressed: widget.onDelete,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ],
    );
  }
}
