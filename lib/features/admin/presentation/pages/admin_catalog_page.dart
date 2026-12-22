import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/remote_portal_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/vegham_widgets.dart';

class AdminCatalogPage extends StatefulWidget {
  const AdminCatalogPage({super.key});

  @override
  State<AdminCatalogPage> createState() => _AdminCatalogPageState();
}

class _AdminCatalogPageState extends State<AdminCatalogPage> {
  final _dio = getIt<RemotePortalStore>().dio;
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _zones = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    _loading = true;
    if (mounted) (context as Element).markNeedsBuild();
    try {
      final catRes =
          await _dio.get<Map<String, dynamic>>(ApiEndpoints.adminCategories);
      final zoneRes =
          await _dio.get<Map<String, dynamic>>(ApiEndpoints.adminZones);
      if (!mounted) return;
      _categories = (catRes.data?['data'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();
      _zones = (zoneRes.data?['data'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) {
        _loading = false;
        (context as Element).markNeedsBuild();
      }
    }
  }

  Future<void> _showCategoryDialog({Map<String, dynamic>? existing}) async {
    final nameCtrl =
        TextEditingController(text: existing?['name']?.toString() ?? '');
    var kind = existing?['kind']?.toString() ?? 'product';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Category' : 'Edit Category'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (existing == null)
              DropdownButtonFormField<String>(
                initialValue: kind,
                decoration: const InputDecoration(labelText: 'Kind'),
                items: const [
                  DropdownMenuItem(value: 'product', child: Text('Product')),
                  DropdownMenuItem(value: 'shop', child: Text('Shop')),
                ],
                onChanged: (v) {
                  if (v != null) kind = v;
                },
              ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Category name'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true || nameCtrl.text.trim().isEmpty) return;
    if (existing == null) {
      await _dio.post<void>(
        ApiEndpoints.adminCategories,
        data: {'kind': kind, 'name': nameCtrl.text.trim()},
      );
    } else {
      await _dio.patch<void>(
        ApiEndpoints.adminCategoryById(existing['id'].toString()),
        data: {'name': nameCtrl.text.trim()},
      );
    }
    await _loadAll();
  }

  Future<void> _showZoneDialog({Map<String, dynamic>? existing}) async {
    final numCtrl =
        TextEditingController(text: existing?['number']?.toString() ?? '');
    final nameCtrl =
        TextEditingController(text: existing?['name']?.toString() ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Zone' : 'Edit Zone'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (existing == null) ...[
              TextField(
                controller: numCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Zone number'),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Zone name'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true || nameCtrl.text.trim().isEmpty) return;
    if (existing == null) {
      final numVal = int.tryParse(numCtrl.text.trim()) ?? 0;
      if (numVal < 1) return;
      await _dio.post<void>(
        ApiEndpoints.adminZones,
        data: {'number': numVal, 'name': nameCtrl.text.trim()},
      );
    } else {
      await _dio.patch<void>(
        ApiEndpoints.adminZoneById(existing['id'].toString()),
        data: {'name': nameCtrl.text.trim()},
      );
    }
    await _loadAll();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.veghamColors;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Categories & Zones'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(56),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Container(
                height: 44,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: colors.outline),
                ),
                child: TabBar(
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: AppColors.forest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  labelColor: AppColors.primary,
                  unselectedLabelColor: colors.muted,
                  tabs: const [
                    Tab(text: 'Categories'),
                    Tab(text: 'Zones'),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _buildCategoriesTab(),
                  _buildZonesTab(),
                ],
              ),
      ),
    );
  }

  Widget _buildCategoriesTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: FilledButton.icon(
            onPressed: () => _showCategoryDialog(),
            icon: const Icon(Icons.add),
            label: const Text('Add Category'),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: _categories.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final c = _categories[index];
              return Card(
                child: ListTile(
                  title: Text(c['name'].toString()),
                  subtitle: Text(c['kind'].toString().toUpperCase()),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _showCategoryDialog(existing: c),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final ok = await showConfirmActionSheet(
                            context,
                            title: 'Delete ${c['name']}?',
                            message: 'This will remove the category.',
                            confirmLabel: 'Delete',
                          );
                          if (ok) {
                            await _dio.delete<void>(
                              ApiEndpoints.adminCategoryById(
                                  c['id'].toString()),
                            );
                            await _loadAll();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildZonesTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: FilledButton.icon(
            onPressed: () => _showZoneDialog(),
            icon: const Icon(Icons.add),
            label: const Text('Add Zone'),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: _zones.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final z = _zones[index];
              return Card(
                child: ListTile(
                  title: Text(z['name'].toString()),
                  subtitle: Text('Zone #${z['number']}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _showZoneDialog(existing: z),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final ok = await showConfirmActionSheet(
                            context,
                            title: 'Delete ${z['name']}?',
                            message: 'This will remove the delivery zone.',
                            confirmLabel: 'Delete',
                          );
                          if (ok) {
                            await _dio.delete<void>(
                              ApiEndpoints.adminZoneById(z['id'].toString()),
                            );
                            await _loadAll();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
