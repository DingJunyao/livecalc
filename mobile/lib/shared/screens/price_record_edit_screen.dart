import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/i18n/app_formatters.dart';
import '../../core/layout/shell_app_bar.dart';
import '../../features/merchants/models/merchant.dart';
import '../../features/merchants/repositories/merchant_repository.dart';
import '../../features/prices/repositories/price_repository.dart';
import '../../features/products/models/product.dart';
import '../../features/products/repositories/product_repository.dart';
import '../../features/products/screens/product_form_screen.dart'
    show ProductFormPrefill, ProductFormResult;
import '../../l10n/app_localizations.dart';
import '../utils/currency_fmt.dart';
import '../utils/entity_unit_names.dart';
import '../widgets/save_action_button.dart';
import '../../features/profile/providers/save_button_position_provider.dart';

class PriceRecordFormResult {
  final double price;
  final double quantity;
  final String unit;
  final int? merchantId;
  final int? productId;

  /// 换绑后的商品名快照（未换绑/未选择时为 null，调用方沿用记录现值）
  final String? productName;
  final String recordType; // 'purchase' | 'price'
  final DateTime recordedAt;
  final String? notes;
  final String currency;

  const PriceRecordFormResult({
    required this.price,
    required this.quantity,
    required this.unit,
    this.merchantId,
    this.productId,
    this.productName,
    this.recordType = 'purchase',
    required this.recordedAt,
    this.notes,
    this.currency = 'CNY',
  });
}

class ProductOption {
  final int id;
  final String name;
  const ProductOption(this.id, this.name);
}

const priceRecordUnits = [
  'g',
  '100g',
  'kg',
  '斤',
  '个',
  'ml',
  'L',
  '盒',
  '袋',
  '瓶',
  '罐',
  '包',
];

class PriceRecordFormArguments {
  final List<Merchant> merchants;
  final List<ProductOption> products;

  /// 初始商品（仅作为可搜索商品字段的回显种子，可被用户换绑）
  final int? fixedProductId;
  final String? fixedProductName;
  final double? initialPrice;
  final double? initialQuantity;
  final String? initialUnit;
  final int? initialMerchantId;
  final String? initialRecordType; // 'purchase' | 'price'
  final DateTime? initialRecordedAt;
  final String? initialNotes;
  final String? initialCurrency;

  const PriceRecordFormArguments({
    required this.merchants,
    this.products = const [],
    this.fixedProductId,
    this.fixedProductName,
    this.initialPrice,
    this.initialQuantity,
    this.initialUnit,
    this.initialMerchantId,
    this.initialRecordType,
    this.initialRecordedAt,
    this.initialNotes,
    this.initialCurrency,
  });
}

/// 编辑页商家候选：翻页取全（只取一页会截断较早创建的店，
/// 「苏果超市明发江湾新城店」曾因此从下拉里消失）；失败返回空列表，
/// 不阻塞打开编辑页。
Future<List<Merchant>> loadEditScreenMerchants({
  MerchantRepository? repository,
}) async {
  try {
    return await (repository ?? MerchantRepository()).fetchAll();
  } on Exception {
    return const [];
  }
}

/// 编辑/记录价格全屏页（对齐新增页 [PriceRecordFormScreen] 的字段顺序与样式：
/// 商家在前、价格带币种下拉、inline label）。
class PriceRecordEditScreen extends ConsumerStatefulWidget {
  final PriceRecordFormArguments arguments;

  /// 测试注入，缺省用真实 repository。
  final PriceRepository? priceRepository;

  /// 测试注入：商品搜索（缺省用真实 repository）。
  final ProductRepository? productRepository;

  /// 测试注入：全局单位名加载器（缺省走 /units/）。
  final Future<List<String>> Function()? globalUnitNamesLoader;

  /// 测试注入：实体自定义单位名加载器（缺省走 /entities/...）。
  final Future<List<String>> Function(int productId)? unitNamesLoader;

  const PriceRecordEditScreen({
    super.key,
    required this.arguments,
    this.priceRepository,
    this.productRepository,
    this.globalUnitNamesLoader,
    this.unitNamesLoader,
  });

  @override
  ConsumerState<PriceRecordEditScreen> createState() =>
      _PriceRecordEditScreenState();
}

class _PriceRecordEditScreenState extends ConsumerState<PriceRecordEditScreen> {
  late final TextEditingController _priceController;
  late final TextEditingController _quantityController;
  late final TextEditingController _merchantController;
  late final TextEditingController _notesController;
  late final TextEditingController _productController;
  late final PriceRepository _priceRepo;
  late final ProductRepository _productRepo;
  late String _unit;
  int? _merchantId;
  int? _productId;

  /// 允许换绑商品时的搜索态（对齐新增页：300ms 防抖 + 请求序号）
  Product? _selectedProduct;
  List<Product> _productResults = const [];
  bool _searchingProduct = false;
  Timer? _productSearchDebounce;
  int _productSearchSeq = 0;

  /// 用户本轮编辑过商品文本：区分「打开时的初始回显」与「真的搜索过且无结果」，
  /// 避免刚进页面就误显示「未找到，新增商品」入口
  bool _productSearchEdited = false;

  /// 当前商品（及其关联原料）的自定义单位名，价格单位下拉里排在最前
  List<String> _customUnits = const [];

  /// 全局单位基准（服务端 /units/ 现拉；失败时回退硬编码常量）
  List<String> _baseUnits = const [];
  int _unitsSeq = 0;
  late bool _isPurchase;
  late DateTime _recordedAt;
  String _currency = 'CNY';
  String _currencySymbol = '¥';
  List<Map<String, dynamic>> _currencies = const [];

  @override
  void initState() {
    super.initState();
    final args = widget.arguments;
    _priceRepo = widget.priceRepository ?? PriceRepository();
    _priceController = TextEditingController(
      text: args.initialPrice == null
          ? ''
          : args.initialPrice!.toStringAsFixed(2),
    );
    _quantityController = TextEditingController(
      text: args.initialQuantity == null
          ? '1'
          : _formatQuantity(args.initialQuantity!),
    );
    _unit = args.initialUnit ?? '斤';
    final merchantName = _findMerchantName(args.initialMerchantId);
    _merchantId = merchantName.isEmpty ? null : args.initialMerchantId;
    _merchantController = TextEditingController(text: merchantName);
    _productId = args.fixedProductId ?? args.products.firstOrNull?.id;
    _productController = TextEditingController(
      text: args.fixedProductName ??
          args.products.where((p) => p.id == _productId).firstOrNull?.name ??
          '',
    );
    _productRepo = widget.productRepository ?? ProductRepository();
    _isPurchase = args.initialRecordType == null
        ? true
        : args.initialRecordType != 'price';
    _recordedAt = args.initialRecordedAt ?? DateTime.now();
    _notesController = TextEditingController(text: args.initialNotes ?? '');
    // 币种优先级：记录原币种 > 商家默认币种 > CNY
    var initialCurrency = args.initialCurrency ?? '';
    if (initialCurrency.isEmpty) {
      final m = args.merchants.where((m) => m.id == _merchantId).firstOrNull;
      final code = m?.defaultCurrency ?? m?.effectiveCurrency ?? '';
      initialCurrency = code.isNotEmpty ? code : 'CNY';
    }
    _currency = initialCurrency;
    _currencySymbol = currencySymbol(_currency);
    _loadCurrencies();
    _loadGlobalUnits();
    if (_productId != null) {
      _loadCustomUnits(_productId!);
    }
  }

  /// 拉全局单位表作为下拉基准（与 web / 新增页同口径）。
  /// 硬编码常量只作兜底：它缺 桶/把/条/块/颗 以及大写 mL 等，
  /// 曾导致用这些单位记下的价格记录在编辑页里选不回来。
  Future<void> _loadGlobalUnits() async {
    final names =
        await (widget.globalUnitNamesLoader?.call() ?? loadGlobalUnitNames());
    if (!mounted) return;
    setState(() {
      _baseUnits = mergePriceUnitOptions(names, priceRecordUnits);
    });
  }

  /// 拉取「商品 + 关联原料」的自定义单位，并到价格单位下拉最前。
  /// 记录本身用的自定义单位（如「桶」）即便已停用也要保留在列表里，
  /// 否则 DropdownButton 会因为初始值不在 items 中而断言失败。
  Future<void> _loadCustomUnits(int productId) async {
    final seq = ++_unitsSeq;
    final names = await (widget.unitNamesLoader?.call(productId) ??
        loadEntityUnitNames(
          entityType: 'product',
          entityId: productId,
        ));
    if (!mounted || seq != _unitsSeq) return;
    setState(() => _customUnits = names);
  }

  @override
  void dispose() {
    _priceController.dispose();
    _quantityController.dispose();
    _merchantController.dispose();
    _notesController.dispose();
    _productController.dispose();
    _productSearchDebounce?.cancel();
    super.dispose();
  }

  /// 换绑商品搜索（对齐新增页：300ms 防抖 + 请求序号，防 IME 组合态重复触发）。
  void _searchProducts(String query) {
    final q = query.trim();
    _productSearchDebounce?.cancel();
    final seq = ++_productSearchSeq;
    if (q.isEmpty) {
      setState(() {
        _productResults = const [];
        _searchingProduct = false;
      });
      return;
    }
    setState(() => _searchingProduct = true);
    _productSearchDebounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final page = await _productRepo.search(search: q, limit: 10);
        if (!mounted || seq != _productSearchSeq) return;
        setState(() {
          _productResults = page.items;
          _searchingProduct = false;
        });
      } on Exception {
        if (!mounted || seq != _productSearchSeq) return;
        setState(() {
          _productResults = const [];
          _searchingProduct = false;
        });
      }
    });
  }

  /// 用户手动编辑商品文本 → 撤销选中（编辑态必须有确定商品，保存前需重新点选）
  void _onProductTextChanged(String value) {
    _productSearchEdited = value.trim().isNotEmpty;
    if (_productId != null) {
      setState(() {
        _productId = null;
        _selectedProduct = null;
      });
    } else {
      setState(() => _selectedProduct = null);
    }
    _searchProducts(value);
  }

  void _selectProduct(Product p) {
    _productController.text = p.name;
    setState(() {
      _selectedProduct = p;
      _productId = p.id;
      _productResults = const [];
    });
    _loadCustomUnits(p.id);
  }

  /// 换绑搜索无结果：带名称跳新增商品页，返回自动选中新商品
  Future<void> _createProductFromName() async {
    final name = _productController.text.trim();
    if (name.isEmpty) return;
    final saved = await context.push<ProductFormResult>(
      '/products/new',
      extra: ProductFormPrefill(name: name),
    );
    if (saved?.product != null && mounted) {
      _selectProduct(saved!.product!);
    }
  }

  Future<void> _loadCurrencies() async {
    try {
      final resp = await _priceRepo.client.dio.get('/currencies');
      final data = resp.data;
      final list = (data is List)
          ? data
          : ((data is Map) ? (data['items'] as List?) : null) ?? const [];
      if (!mounted) return;
      setState(() => _currencies = [
            for (final item in list)
              if (item is Map) Map<String, dynamic>.from(item),
          ]);
    } catch (_) {
      // 币种加载失败保持默认 CNY
    }
  }

  String _findMerchantName(int? id) {
    if (id == null) return '';
    for (final merchant in widget.arguments.merchants) {
      if (merchant.id == id) return merchant.name;
    }
    return '';
  }

  String _formatQuantity(double quantity) {
    if (quantity == quantity.truncateToDouble()) {
      return quantity.toInt().toString();
    }
    return quantity.toStringAsFixed(2);
  }

  Future<void> _pickRecordedAt() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _recordedAt,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_recordedAt),
    );
    if (time == null || !mounted) return;
    setState(() {
      _recordedAt =
          DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  void _submit() {
    final price = double.tryParse(_priceController.text.trim());
    final quantity = double.tryParse(_quantityController.text.trim());
    final l10n = AppLocalizations.of(context);
    if (price == null || price <= 0) {
      _toast(l10n.priceValidRequired);
      return;
    }
    if (quantity == null || quantity <= 0) {
      _toast(l10n.priceQuantityRequired);
      return;
    }
    // 必须是确定商品：改了文本没点选 → 保存前必须重新选择
    //（编辑态不能像新增那样按名称自动建商品）。
    if (_productId == null) {
      _toast(l10n.priceProductRequired);
      return;
    }
    final notes = _notesController.text.trim();
    Navigator.of(context).pop(
      PriceRecordFormResult(
        price: price,
        quantity: quantity,
        unit: _unit,
        merchantId: _merchantId,
        productId: _productId,
        productName: _selectedProduct?.name,
        recordType: _isPurchase ? 'purchase' : 'price',
        recordedAt: _recordedAt,
        notes: notes.isEmpty ? null : notes,
        currency: _currency,
      ),
    );
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _currencyName(Map<String, dynamic> currency) {
    final displayName = currency['display_name']?.toString();
    if (displayName != null && displayName.trim().isNotEmpty) {
      return displayName;
    }
    final name = currency['name']?.toString();
    if (name != null && name.trim().isNotEmpty) return name;
    return currency['code']?.toString() ?? '';
  }

  String _currencyLabel(Map<String, dynamic> currency) {
    final code = currency['code']?.toString() ?? '';
    final name = _currencyName(currency);
    return name == code ? code : '$name $code';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final args = widget.arguments;
    final isEdit = args.initialPrice != null;
    final l10n = AppLocalizations.of(context);
    final savePosition = ref.watch(saveButtonPositionProvider);
    return Scaffold(
      appBar: ShellAppBar(
        title: Text(isEdit ? l10n.priceEditTitle : l10n.priceRecordTitle),
        actions: [
          ...saveAppBarActions(
            context: context,
            position: savePosition,
            onSave: _submit,
            label: isEdit ? l10n.commonSave : l10n.commonAdd,
          ),
        ],
      ),
      bottomNavigationBar: saveBottomBar(
        context: context,
        position: savePosition,
        onSave: _submit,
        label: isEdit ? l10n.commonSave : l10n.commonAdd,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 商家（置于商品前）
              Autocomplete<Merchant>(
                optionsBuilder: (value) {
                  final text = value.text.toLowerCase();
                  if (text.isEmpty) return args.merchants;
                  return args.merchants
                      .where((merchant) =>
                          merchant.name.toLowerCase().contains(text))
                      .toList();
                },
                displayStringForOption: (merchant) => merchant.name,
                onSelected: (merchant) {
                  _merchantController.text = merchant.name;
                  setState(() {
                    _merchantId = merchant.id;
                    final code =
                        merchant.defaultCurrency ?? merchant.effectiveCurrency;
                    if (code != null && code.isNotEmpty) {
                      _currency = code;
                      _currencySymbol = currencySymbol(code);
                    }
                  });
                  // 选中即释放焦点：否则后续扫码/选日期等操作回来时，
                  // Autocomplete 会随焦点恢复重新弹出商家下拉。
                  FocusManager.instance.primaryFocus?.unfocus();
                },
                fieldViewBuilder: (
                  context,
                  controller,
                  focusNode,
                  onFieldSubmitted,
                ) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (_merchantController.text != controller.text) {
                      controller.text = _merchantController.text;
                    }
                  });
                  return TextField(
                    controller: controller,
                    focusNode: focusNode,
                    decoration: InputDecoration(
                      labelText: l10n.priceMerchantLabel,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onSubmitted: (_) => onFieldSubmitted(),
                    onChanged: (value) {
                      // 回写镜像：上方 postFrame 每次 rebuild 都会把
                      // _merchantController 推回输入框。用户编辑只落在内部
                      // controller 上时，下一帧就被旧商家名整体还原（光标跳到
                      // 末尾，表现为「选中部分文本删不掉、退格只从末尾删」）。
                      // 两边保持一致，postFrame 比较相等便不会回写。
                      if (_merchantController.text != value) {
                        _merchantController.text = value;
                      }
                      // 文本被改动后不再信任 _merchantId；要保留必须重新点选
                      // （onSelected 程序化赋值不会走 onChanged，选中流程不受影响）
                      if (_merchantId != null) {
                        setState(() => _merchantId = null);
                      }
                    },
                  );
                },
              ),
              const SizedBox(height: 16),
              // 商品：统一为可搜索字段（所有入口一致，可换绑到已有商品；
              // 改文本未点选时保存会被拦截提示）。
              TextField(
                controller: _productController,
                decoration: InputDecoration(
                  labelText: l10n.priceProductLabel,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  suffixIcon: _searchingProduct
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                ),
                onChanged: _onProductTextChanged,
              ),
              if (_productResults.isNotEmpty)
                Card(
                  margin: const EdgeInsets.only(top: 8),
                  child: Column(
                    children: [
                      for (final p in _productResults)
                        ListTile(
                          dense: true,
                          title: Text(p.name),
                          onTap: () => _selectProduct(p),
                        ),
                    ],
                  ),
                ),
              // 搜索无结果且未选中商品：提供「新增商品」入口（预填名称，返回自动选中）
              if (_productSearchEdited &&
                  _selectedProduct == null &&
                  !_searchingProduct &&
                  _productResults.isEmpty &&
                  _productController.text.trim().isNotEmpty)
                Card(
                  margin: const EdgeInsets.only(top: 8),
                  child: ListTile(
                    dense: true,
                    leading: const Icon(Icons.add_business_outlined),
                    title: Text(
                      l10n.priceNoProductFoundCreate(
                        _productController.text.trim(),
                      ),
                    ),
                    onTap: _createProductFromName,
                  ),
                ),
              const SizedBox(height: 16),
              // 价格（带币种下拉，对齐新增页样式）
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _priceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.priceLabel,
                        prefixText: _currencySymbol,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 132,
                    child: DropdownButtonFormField<String>(
                      key: ValueKey(_currency),
                      initialValue: _currency,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.priceCurrencyLabel,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: _currencies.isEmpty
                          ? [
                              DropdownMenuItem(
                                value: _currency,
                                child: Text(_currency),
                              ),
                            ]
                          : [
                              for (final c in _currencies)
                                DropdownMenuItem(
                                  value: c['code'] as String,
                                  child: Text(_currencyLabel(c)),
                                ),
                            ],
                      // 收起时只显示三字母代码，展开列表显示全称+代码
                      selectedItemBuilder: (context) => _currencies.isEmpty
                          ? [
                              DropdownMenuItem(
                                value: _currency,
                                child: Text(_currency),
                              ),
                            ]
                          : [
                              for (final c in _currencies)
                                DropdownMenuItem(
                                  value: c['code'] as String,
                                  child: Text(c['code'] as String),
                                ),
                            ],
                      onChanged: (code) {
                        if (code == null) return;
                        setState(() {
                          _currency = code;
                          _currencySymbol = currencySymbol(code);
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _quantityController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.priceQuantityLabel,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _unit,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.priceUnitLabel,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: [
                        for (final unit in mergePriceUnitOptions(
                          _customUnits,
                          _baseUnits.isEmpty ? priceRecordUnits : _baseUnits,
                          current: _unit,
                        ))
                          DropdownMenuItem(value: unit, child: Text(unit)),
                      ],
                      onChanged: (value) =>
                          setState(() => _unit = value ?? '斤'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.priceIncludeInSpending),
                subtitle: Text(l10n.priceIncludeInSpendingDescription),
                value: _isPurchase,
                onChanged: (v) => setState(() => _isPurchase = v),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.schedule),
                title: Text(l10n.priceRecordedAt),
                trailing: Text(
                  formatDateTime(_recordedAt),
                  style: theme.textTheme.bodyMedium,
                ),
                onTap: _pickRecordedAt,
              ),
              TextField(
                controller: _notesController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: l10n.priceNotesLabel,
                  hintText: l10n.priceNotesHint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
