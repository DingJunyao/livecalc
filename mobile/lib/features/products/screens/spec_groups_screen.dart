import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/shell_app_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/screens/nutrition_edit_screen.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/error_display.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../nutrition/repositories/nutrition_repository.dart';
import '../models/product.dart';
import '../repositories/product_repository.dart';

/// 商品规格组管理：新建、成员、共享营养、删除。
class SpecGroupsScreen extends StatefulWidget {
  const SpecGroupsScreen({super.key});

  @override
  State<SpecGroupsScreen> createState() => _SpecGroupsScreenState();
}

class _SpecGroupsScreenState extends State<SpecGroupsScreen> {
  final _repo = ProductRepository();
  final _nutritionRepo = NutritionRepository();

  List<Map<String, dynamic>> _groups = const [];
  final Map<int, Map<String, dynamic>> _comparisons = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await _repo.listAllSpecGroups();
      final comparisons = <int, Map<String, dynamic>>{};
      for (final group in rows) {
        final gid = group['id'];
        if (gid is! int) continue;
        try {
          comparisons[gid] = await _repo.getSpecGroupComparison(gid);
        } catch (_) {
          // 比价失败不影响组管理
        }
      }
      if (!mounted) return;
      setState(() {
        _groups = rows;
        _comparisons
          ..clear()
          ..addAll(comparisons);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _showCreate() async {
    final l10n = AppLocalizations.of(context);
    final nameController = TextEditingController();
    final searchController = TextEditingController();
    List<Product> products = const [];
    Product? selected;
    var loadingProducts = true;
    var loadStarted = false;
    var creating = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          Future<void> loadProducts(String query) async {
            setDialogState(() => loadingProducts = true);
            try {
              final page = await _repo.search(
                search: query,
                limit: 20,
                sortBy: 'created_at',
              );
              if (!dialogContext.mounted) return;
              setDialogState(() {
                products = page.items;
                loadingProducts = false;
              });
            } catch (_) {
              if (dialogContext.mounted) {
                setDialogState(() {
                  products = const [];
                  loadingProducts = false;
                });
              }
            }
          }

          if (!loadStarted) {
            loadStarted = true;
            Future.microtask(() => loadProducts(''));
          }
          return AlertDialog(
            title: Text(l10n.productSpecGroupCreate),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: l10n.productSpecGroupName,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      labelText: l10n.productSpecGroupPickProduct,
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.search),
                    ),
                    onChanged: (value) => loadProducts(value),
                  ),
                  const SizedBox(height: 8),
                  if (loadingProducts)
                    const LinearProgressIndicator()
                  else
                    SizedBox(
                      height: 220,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: products.length,
                        itemBuilder: (context, index) {
                          final product = products[index];
                          final isSelected = selected?.id == product.id;
                          return ListTile(
                            dense: true,
                            selected: isSelected,
                            title: Text(product.name, overflow: TextOverflow.ellipsis),
                            subtitle: product.ingredientName == null
                                ? null
                                : Text(product.ingredientName!,
                                    overflow: TextOverflow.ellipsis),
                            trailing: isSelected
                                ? const Icon(Icons.check, color: Colors.green)
                                : null,
                            onTap: () => setDialogState(() {
                              selected = product;
                              nameController.text = product.name;
                            }),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.commonCancel),
              ),
              FilledButton(
                onPressed: creating ||
                        selected == null ||
                        nameController.text.trim().isEmpty
                    ? null
                    : () async {
                        setDialogState(() => creating = true);
                        try {
                          await _repo.createSpecGroup(
                            name: nameController.text.trim(),
                            ingredientId: selected!.ingredientId!,
                            initialProductId: selected!.id,
                          );
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop();
                          }
                          await _load();
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.productSpecGroupCreated)),
                          );
                        } catch (e) {
                          if (dialogContext.mounted) {
                            setDialogState(() => creating = false);
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.commonSaveFailedRetry)),
                            );
                          }
                        }
                      },
                child: creating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.commonSave),
              ),
            ],
          );
        },
      ),
    );
    nameController.dispose();
    searchController.dispose();
  }

  Future<void> _editNutrition(Map<String, dynamic> group) async {
    final info = await _repo.getSpecGroupNutrition(group['id'] as int);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NutritionEditScreen(
          entityType: 'spec_group',
          entityId: group['id'] as int,
          entityName: group['name']?.toString(),
          nutrition: info,
          allowUsda: false,
          allowClear: true,
          onSave: (nutrients, basis) => _nutritionRepo.saveSpecGroupNutrition(
            group['id'] as int,
            nutrients,
            basis: basis,
          ),
          onClear: () =>
              _nutritionRepo.clearSpecGroupNutrition(group['id'] as int),
        ),
      ),
    );
    await _load();
  }

  Future<void> _editGroup(Map<String, dynamic> group) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: group['name']?.toString() ?? '');
    var saving = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(l10n.productSpecGroupEdit),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(
              labelText: l10n.productSpecGroupName,
              border: const OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: saving || controller.text.trim().isEmpty
                  ? null
                  : () async {
                      setDialogState(() => saving = true);
                      try {
                        final res = await _repo.updateSpecGroup(
                          group['id'] as int,
                          name: controller.text.trim(),
                        );
                        final pending = res['status'] == 'pending' ||
                            res['proposal_id'] != null;
                        if (dialogContext.mounted) {
                          Navigator.of(dialogContext).pop();
                        }
                        await _load();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(pending
                                ? l10n.commonSubmittedPendingReview
                                : l10n.productSpecGroupUpdated),
                          ),
                        );
                      } catch (_) {
                        if (dialogContext.mounted) {
                          setDialogState(() => saving = false);
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.commonSaveFailedRetry)),
                          );
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.commonSave),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  Future<void> _delete(Map<String, dynamic> group) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.productSpecGroupDelete),
        content: Text(l10n.productSpecGroupDeleteConfirm(
          group['name']?.toString() ?? '',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final res = await _repo.deleteSpecGroup(group['id'] as int);
      final pending = res['status'] == 'pending' || res['proposal_id'] != null;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pending
              ? l10n.commonSubmittedPendingReview
              : l10n.productSpecGroupDeleted),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.commonSaveFailedRetry)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: ShellAppBar(
        title: Text(l10n.productSpecGroupManage),
        leading: const AppBackButton(),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: l10n.productSpecGroupCreate,
            onPressed: _showCreate,
          ),
        ],
      ),
      body: _loading
          ? const LoadingIndicator()
          : _error != null
              ? ErrorDisplay(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      if (_groups.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: Text(
                              l10n.productSpecGroupEmpty,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ),
                      for (final group in _groups)
                        Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        (group['name'] ?? '').toString(),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                    ),
                                    Chip(
                                      label: Text(
                                        l10n.productSpecGroupMemberCount(
                                          (group['member_count'] as num?)?.toInt() ?? 0,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final member in (group['members'] as List? ?? const []))
                                      ActionChip(
                                        label: Text(
                                          (member['name'] ?? '').toString(),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        onPressed: () => context.push(
                                          '/products/${member['id']}',
                                        ),
                                      ),
                                  ],
                                ),
                                if ((_comparisons[group['id']]?['members'] as List?)?.isNotEmpty ?? false) ...[
                                  const SizedBox(height: 4),
                                  Divider(height: 12),
                                  for (final row in (_comparisons[group['id']]!['members'] as List))
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 2),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              (row['name'] ?? '').toString(),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (row['is_best'] == true)
                                            const Padding(
                                              padding: EdgeInsets.only(right: 6),
                                              child: Icon(Icons.star,
                                                  size: 16, color: Colors.green),
                                            ),
                                          Text(
                                            row['unit_price'] != null
                                                ? '${(row['unit_price'] as num).toStringAsFixed(2)} ${row['unit_label'] ?? ''}'
                                                : l10n.productSpecGroupNoComparablePrice,
                                            style: TextStyle(
                                              color: row['is_best'] == true
                                                  ? Colors.green
                                                  : null,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton.icon(
                                      onPressed: () => _editGroup(group),
                                      icon: const Icon(Icons.edit_outlined, size: 18),
                                      label: Text(l10n.commonEdit),
                                    ),
                                    TextButton.icon(
                                      onPressed: () => _editNutrition(group),
                                      icon: const Icon(Icons.food_bank_outlined, size: 18),
                                      label: Text(l10n.productSpecGroupEditNutrition),
                                    ),
                                    TextButton.icon(
                                      onPressed: () => _delete(group),
                                      icon: const Icon(Icons.delete_outline, size: 18),
                                      label: Text(l10n.commonDelete),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}
