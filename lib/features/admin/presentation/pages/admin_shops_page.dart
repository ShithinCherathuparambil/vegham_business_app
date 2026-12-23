import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/svg_icon_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/vegham_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../shop/domain/shop_entities.dart';
import 'admin_catalog_page.dart';

class AdminShopsPage extends StatelessWidget {
  const AdminShopsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.veghamColors;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        drawer: Drawer(
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  color: AppColors.forest,
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VeghamWordmark(light: true, fontSize: 18),
                      SizedBox(height: 16),
                      Text(
                        'Admin Portal',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.onSurfaceDark,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Shop Approvals & Network Management',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.mutedDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: const Text('Categories & Zones'),
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AdminCatalogPage(),
                      ),
                    );
                  },
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.of(context).pop();
                      final ok = await showConfirmActionSheet(
                        context,
                        title: 'Logout?',
                        message:
                            'You will need to sign in again to access the admin portal.',
                        confirmLabel: 'Logout',
                      );
                      if (ok && context.mounted) {
                        await context.read<AuthCubit>().logout();
                      }
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                  ),
                ),
              ],
            ),
          ),
        ),
        appBar: AppBar(
          title: const Text('Admin • Shop Approvals'),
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
                  labelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  tabs: const [
                    Tab(text: 'Pending'),
                    Tab(text: 'Approved'),
                    Tab(text: 'Rejected'),
                    Tab(text: 'Deactive'),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: const TabBarView(
          children: [
            _PaginatedAdminShopList(status: ShopStatus.pending),
            _PaginatedAdminShopList(status: ShopStatus.approved),
            _PaginatedAdminShopList(status: ShopStatus.rejected),
            _PaginatedAdminShopList(status: ShopStatus.inactive),
          ],
        ),
      ),
    );
  }
}

class _PaginatedAdminShopList extends StatefulWidget {
  const _PaginatedAdminShopList({required this.status});

  final ShopStatus status;

  @override
  State<_PaginatedAdminShopList> createState() =>
      _PaginatedAdminShopListState();
}

class _PaginatedAdminShopListState extends State<_PaginatedAdminShopList> {
  final _repo = getIt<ShopRepository>();
  final _scrollCtrl = ScrollController();
  final _listKey = GlobalKey<AnimatedListState>();

  final List<Shop> _items = [];
  final Set<String> _busyIds = {};
  int _page = 1;
  bool _hasMore = true;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
            _scrollCtrl.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMore &&
        !_isLoading) {
      _loadMore();
    }
  }

  Future<void> _loadInitial() async {
    _isLoading = true;
    _error = null;
    if (mounted) (context as Element).markNeedsBuild();

    try {
      final result = await _repo.getAdminShopsPage(
        status: widget.status,
        page: 1,
        limit: 15,
      );
      if (!mounted) return;
      _items
        ..clear()
        ..addAll(result.items);
      _page = 1;
      _hasMore = result.hasMore;
      _isLoading = false;
      (context as Element).markNeedsBuild();
    } catch (e) {
      if (!mounted) return;
      _isLoading = false;
      _error = e.toString();
      (context as Element).markNeedsBuild();
    }
  }

  Future<void> _loadMore() async {
    _isLoadingMore = true;
    if (mounted) (context as Element).markNeedsBuild();

    try {
      final nextPage = _page + 1;
      final result = await _repo.getAdminShopsPage(
        status: widget.status,
        page: nextPage,
        limit: 15,
      );
      if (!mounted) return;
      _items.addAll(result.items);
      _page = nextPage;
      _hasMore = result.hasMore;
      _isLoadingMore = false;
      (context as Element).markNeedsBuild();
    } catch (_) {
      if (!mounted) return;
      _isLoadingMore = false;
      (context as Element).markNeedsBuild();
    }
  }

  Future<void> _updateStatus(
    int index,
    Shop shop,
    ShopStatus nextStatus, {
    String? reason,
  }) async {
    final (String title, String message, String confirmLabel, bool destructive) =
        switch (nextStatus) {
      ShopStatus.approved => (
          'Approve ${shop.shopName}?',
          'This shop will become active and able to manage products.',
          'Approve',
          false,
        ),
      ShopStatus.rejected => (
          'Reject ${shop.shopName}?',
          'The owner will be notified to update their registration.',
          'Reject',
          true,
        ),
      ShopStatus.inactive => (
          'Deactivate ${shop.shopName}?',
          'This will pause the shop and block product management.',
          'Deactivate',
          true,
        ),
      ShopStatus.pending => (
          'Move ${shop.shopName} to Pending?',
          'The shop will require re-approval.',
          'Confirm',
          false,
        ),
    };

    final confirmed = await showConfirmActionSheet(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      isDestructive: destructive,
    );
    if (!confirmed || !mounted) return;

    _busyIds.add(shop.id);
    if (mounted) (context as Element).markNeedsBuild();

    try {
      await _repo.updateShopStatus(
        shopId: shop.id,
        status: nextStatus,
        rejectionReason: reason,
        version: shop.version,
      );
      if (!mounted) return;
      _busyIds.remove(shop.id);
      if (index >= 0 && index < _items.length && _items[index].id == shop.id) {
        final removed = _items.removeAt(index);
        _listKey.currentState?.removeItem(
          index,
          (ctx, animation) => SizeTransition(
            sizeFactor: animation,
            child: FadeTransition(
              opacity: animation,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _AdminShopCard(
                  shop: removed,
                  isBusy: false,
                  onApprove: () {},
                  onReject: () {},
                  onDeactivate: () {},
                ),
              ),
            ),
          ),
          duration: const Duration(milliseconds: 220),
        );
      }
      (context as Element).markNeedsBuild();
    } catch (e) {
      if (!mounted) return;
      _busyIds.remove(shop.id);
      (context as Element).markNeedsBuild();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _items.isEmpty) {
      return ErrorState(message: _error!, onRetry: _loadInitial);
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadInitial,
        child: ListView(
          children: [
            const SizedBox(height: 120),
            EmptyState(
              title: switch (widget.status) {
                ShopStatus.pending => 'No pending shops',
                ShopStatus.approved => 'No approved shops',
                ShopStatus.rejected => 'No rejected shops',
                ShopStatus.inactive => 'No inactive shops',
              },
              message: 'Pull down to refresh.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInitial,
      child: AnimatedList(
        key: _listKey,
        controller: _scrollCtrl,
        padding: const EdgeInsets.all(20),
        initialItemCount: _items.length + (_isLoadingMore ? 1 : 0),
        itemBuilder: (context, index, animation) {
          if (index >= _items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }

          final shop = _items[index];
          return FadeTransition(
            opacity: animation,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _AdminShopCard(
                key: ValueKey(shop.id),
                shop: shop,
                isBusy: _busyIds.contains(shop.id),
                onApprove: () =>
                    _updateStatus(index, shop, ShopStatus.approved),
                onReject: () => _updateStatus(
                  index,
                  shop,
                  ShopStatus.rejected,
                  reason: 'Please verify shop address and photograph.',
                ),
                onDeactivate: () =>
                    _updateStatus(index, shop, ShopStatus.inactive),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AdminShopCard extends StatelessWidget {
  const _AdminShopCard({
    super.key,
    required this.shop,
    required this.isBusy,
    required this.onApprove,
    required this.onReject,
    required this.onDeactivate,
  });

  final Shop shop;
  final bool isBusy;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onDeactivate;

  @override
  Widget build(BuildContext context) {
    final tone = switch (shop.status) {
      ShopStatus.approved => StatusTone.success,
      ShopStatus.pending => StatusTone.warning,
      ShopStatus.rejected => StatusTone.error,
      ShopStatus.inactive => StatusTone.neutral,
    };
    final colors = context.veghamColors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppSvgIcon.store.svg(size: 18, color: AppColors.forest),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    shop.shopName.isNotEmpty ? shop.shopName : 'Unnamed Shop',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                StatusChip(label: shop.status.label, tone: tone),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                AppSvgIcon.user4.svg(size: 14, color: colors.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    [
                      if (shop.ownerName.isNotEmpty) shop.ownerName,
                      if (shop.mobile.isNotEmpty) shop.mobile,
                      shop.zoneDisplay,
                    ].join(' • '),
                    style: TextStyle(fontSize: 13, color: colors.muted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                AppSvgIcon.location.svg(size: 14, color: colors.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    [
                      if (shop.category.isNotEmpty) shop.category,
                      if (shop.address.isNotEmpty) shop.address,
                    ].join(' • '),
                    style: TextStyle(fontSize: 13, color: colors.muted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (shop.status != ShopStatus.approved)
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: isBusy ? null : onApprove,
                    child: const Text('Approve'),
                  ),
                if (shop.status != ShopStatus.rejected)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: isBusy ? null : onReject,
                    child: const Text('Reject'),
                  ),
                if (shop.status == ShopStatus.approved)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: isBusy ? null : onDeactivate,
                    child: const Text('Deactivate'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
