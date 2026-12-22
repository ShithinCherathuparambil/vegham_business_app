import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/svg_icon_extensions.dart';
import '../../../../core/formatters/money_formatter.dart';
import '../../../../core/network/remote_portal_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/vegham_charts.dart';
import '../../../../core/widgets/vegham_widgets.dart';
import '../../../auth/domain/auth_entities.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/pages/change_password_page.dart';
import '../../../products/domain/product_entities.dart';
import '../../../products/presentation/cubit/product_list_cubit.dart';
import '../../../shop/domain/shop_entities.dart';

class OwnerShellPage extends StatefulWidget {
  const OwnerShellPage({super.key, required this.shop, required this.user});

  final Shop shop;
  final AuthUser user;

  @override
  State<OwnerShellPage> createState() => _OwnerShellPageState();
}

class _OwnerShellPageState extends State<OwnerShellPage> {
  final _tabIndex = ValueNotifier<int>(0);

  @override
  void dispose() {
    _tabIndex.dispose();
    super.dispose();
  }

  List<Widget> _buildAnalyticsSection(
    BuildContext context,
    ProductListState state,
    VeghamColors colors,
  ) {
    final lowStockCount = state.allProducts
        .where((p) => p.isEffectivelyAvailable && p.quantity <= 5)
        .length;
    final healthyCount = (state.availableCount - lowStockCount).clamp(0, 99999);

    final categoryCounts = <String, int>{};
    for (final p in state.allProducts) {
      if (p.category.isEmpty) continue;
      categoryCounts[p.category] = (categoryCounts[p.category] ?? 0) + 1;
    }
    final categoryEntries = categoryCounts.entries
        .map((e) => BarEntry(label: e.key, value: e.value))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return [
      VeghamDonutChart(
        title: 'Stock Availability',
        centerLabel: '${state.totalCount}',
        segments: [
          DonutSegment(
            label: 'In Stock',
            value: healthyCount,
            color: colors.success,
          ),
          DonutSegment(
            label: 'Low Stock (≤5)',
            value: lowStockCount,
            color: colors.warning,
          ),
          DonutSegment(
            label: 'Out of Stock',
            value: state.outOfStockCount,
            color: colors.error,
          ),
        ],
      ),
      const SizedBox(height: 14),
      CategoryBarChart(
        title: 'Products by Category',
        entries: categoryEntries,
      ),
      const SizedBox(height: 14),
      if (getIt.isRegistered<RemotePortalStore>())
        FutureBuilder<OwnerAnalyticsData>(
          future: getIt<RemotePortalStore>().getOwnerAnalytics(),
          builder: (context, snapshot) {
            final analytics = snapshot.data;
            if (analytics == null) {
              return const SizedBox.shrink();
            }
            return Column(
              children: [
                CashflowTrendCard(points: analytics.cashflow),
                const SizedBox(height: 14),
                VeghamDonutChart(
                  title: 'Payment Types',
                  centerLabel:
                      '${analytics.upiCount + analytics.cardCount + analytics.cashCount}',
                  segments: [
                    DonutSegment(
                      label: 'UPI',
                      value: analytics.upiCount,
                      color: AppColors.forest,
                    ),
                    DonutSegment(
                      label: 'Card',
                      value: analytics.cardCount,
                      color: colors.success,
                    ),
                    DonutSegment(
                      label: 'Cash',
                      value: analytics.cashCount,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final destinations = [
      (
        icon: AppSvgIcon.homeUnselected.svg(
          size: 22,
          color: Theme.of(context).colorScheme.onSurface,
        ),
        selectedIcon: AppSvgIcon.homeSelected.svg(
          size: 22,
          color: AppColors.primary,
        ),
        label: 'Home',
      ),
      (
        selectedIcon: AppSvgIcon.category5Copy.svg(
          size: 22,

          color: AppColors.primary,
        ),
        icon: AppSvgIcon.category5.svg(
          size: 22,
          color: Theme.of(context).colorScheme.onSurface,
        ),
        label: 'Products',
      ),
      (
        icon: AppSvgIcon.navProfileUnselected.svg(
          size: 22,
          color: Theme.of(context).colorScheme.onSurface,
        ),
        selectedIcon: AppSvgIcon.navProfileSelected.svg(
          size: 22,
          color: AppColors.primary,
        ),
        label: 'Profile',
      ),
    ];

    return BlocProvider(
      create: (_) =>
          ProductListCubit(getIt<ProductRepository>())
            ..watchShop(widget.shop.id),
      child: ValueListenableBuilder<int>(
        valueListenable: _tabIndex,
        builder: (context, currentIndex, _) {
          final bodyContent = IndexedStack(
            index: currentIndex,
            children: [
              _OverviewTab(
                shop: widget.shop,
                onGoProducts: () => _tabIndex.value = 1,
              ),
              _ProductsTab(shop: widget.shop),
              _ProfileTab(user: widget.user, shop: widget.shop),
            ],
          );

          return LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 768;
              return Scaffold(
                body: isWide
                    ? Row(
                        children: [
                          NavigationRail(
                            selectedIndex: currentIndex,
                            onDestinationSelected: (i) => _tabIndex.value = i,
                            labelType: NavigationRailLabelType.all,
                            destinations: destinations
                                .map(
                                  (d) => NavigationRailDestination(
                                    icon: d.icon,
                                    selectedIcon: d.selectedIcon,
                                    label: Text(d.label),
                                  ),
                                )
                                .toList(),
                          ),
                          const VerticalDivider(width: 1),
                          Expanded(child: bodyContent),
                        ],
                      )
                    : bodyContent,
                bottomNavigationBar: isWide
                    ? null
                    : NavigationBar(
                        selectedIndex: currentIndex,
                        onDestinationSelected: (i) => _tabIndex.value = i,
                        destinations: destinations
                            .map(
                              (d) => NavigationDestination(
                                icon: d.icon,
                                selectedIcon: d.selectedIcon,
                                label: d.label,
                              ),
                            )
                            .toList(),
                      ),
              );
            },
          );
        },
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.shop, required this.onGoProducts});

  final Shop shop;
  final VoidCallback onGoProducts;

  List<Widget> _buildAnalyticsSection(
    BuildContext context,
    ProductListState state,
    VeghamColors colors,
  ) {
    final lowStockCount = state.allProducts
        .where((p) => p.isEffectivelyAvailable && p.quantity <= 5)
        .length;
    final healthyCount = (state.availableCount - lowStockCount).clamp(0, 99999);

    final categoryCounts = <String, int>{};
    for (final p in state.allProducts) {
      if (p.category.isEmpty) continue;
      categoryCounts[p.category] = (categoryCounts[p.category] ?? 0) + 1;
    }
    final categoryEntries = categoryCounts.entries
        .map((e) => BarEntry(label: e.key, value: e.value))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return [
      VeghamDonutChart(
        title: 'Stock Availability',
        centerLabel: '${state.totalCount}',
        segments: [
          DonutSegment(
            label: 'In Stock',
            value: healthyCount,
            color: colors.success,
          ),
          DonutSegment(
            label: 'Low Stock (≤5)',
            value: lowStockCount,
            color: colors.warning,
          ),
          DonutSegment(
            label: 'Out of Stock',
            value: state.outOfStockCount,
            color: colors.error,
          ),
        ],
      ),
      const SizedBox(height: 14),
      CategoryBarChart(
        title: 'Products by Category',
        entries: categoryEntries,
      ),
      const SizedBox(height: 14),
      if (getIt.isRegistered<RemotePortalStore>())
        FutureBuilder<OwnerAnalyticsData>(
          future: getIt<RemotePortalStore>().getOwnerAnalytics(),
          builder: (context, snapshot) {
            final analytics = snapshot.data;
            if (analytics == null) {
              return const SizedBox.shrink();
            }
            return Column(
              children: [
                CashflowTrendCard(points: analytics.cashflow),
                const SizedBox(height: 14),
                VeghamDonutChart(
                  title: 'Payment Types',
                  centerLabel:
                      '${analytics.upiCount + analytics.cardCount + analytics.cashCount}',
                  segments: [
                    DonutSegment(
                      label: 'UPI',
                      value: analytics.upiCount,
                      color: AppColors.forest,
                    ),
                    DonutSegment(
                      label: 'Card',
                      value: analytics.cardCount,
                      color: colors.success,
                    ),
                    DonutSegment(
                      label: 'Cash',
                      value: analytics.cashCount,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.veghamColors;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.forest,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StatusChip(
                            label: shop.status.label,
                            tone: StatusTone.success,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            shop.shopName,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.onSurfaceDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${shop.category} • ${shop.zone.label}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.mutedDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _ShopPhotoImage(
                      photoPath: shop.photoPath,
                      width: 68,
                      height: 68,
                      radius: 14,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () =>
                      context.push('/products/new', extra: shop.id),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Product'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          BlocBuilder<ProductListCubit, ProductListState>(
            builder: (context, state) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: MetricTile(
                          label: 'Total Products',
                          value: '${state.totalCount}',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MetricTile(
                          label: 'Available',
                          value: '${state.availableCount}',
                          accent: colors.success,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MetricTile(
                          label: 'Out of Stock',
                          value: '${state.outOfStockCount}',
                          accent: colors.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ..._buildAnalyticsSection(context, state, colors),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Recent Products',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.forest,
                        ),
                        onPressed: onGoProducts,
                        child: const Text(
                          'See all',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (state.allProducts.isEmpty)
                    EmptyState(
                      title: 'No products yet',
                      message: 'Add your first product to start selling.',
                      actionLabel: 'Add Product',
                      onAction: () =>
                          context.push('/products/new', extra: shop.id),
                    )
                  else
                    ...state.allProducts
                        .take(4)
                        .map(
                          (p) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _ProductCard(
                              product: p,
                              isBusy: state.busyProductIds.contains(p.id),
                            ),
                          ),
                        ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProductsTab extends StatefulWidget {
  const _ProductsTab({required this.shop});
  final Shop shop;

  @override
  State<_ProductsTab> createState() => _ProductsTabState();
}

class _ProductsTabState extends State<_ProductsTab> {
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value, ProductListCubit cubit) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      cubit.setQuery(value);
    });
  }

  List<Widget> _buildAnalyticsSection(
    BuildContext context,
    ProductListState state,
    VeghamColors colors,
  ) {
    final lowStockCount = state.allProducts
        .where((p) => p.isEffectivelyAvailable && p.quantity <= 5)
        .length;
    final healthyCount = (state.availableCount - lowStockCount).clamp(0, 99999);

    final categoryCounts = <String, int>{};
    for (final p in state.allProducts) {
      if (p.category.isEmpty) continue;
      categoryCounts[p.category] = (categoryCounts[p.category] ?? 0) + 1;
    }
    final categoryEntries = categoryCounts.entries
        .map((e) => BarEntry(label: e.key, value: e.value))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return [
      VeghamDonutChart(
        title: 'Stock Availability',
        centerLabel: '${state.totalCount}',
        segments: [
          DonutSegment(
            label: 'In Stock',
            value: healthyCount,
            color: colors.success,
          ),
          DonutSegment(
            label: 'Low Stock (≤5)',
            value: lowStockCount,
            color: colors.warning,
          ),
          DonutSegment(
            label: 'Out of Stock',
            value: state.outOfStockCount,
            color: colors.error,
          ),
        ],
      ),
      const SizedBox(height: 14),
      CategoryBarChart(
        title: 'Products by Category',
        entries: categoryEntries,
      ),
      const SizedBox(height: 14),
      if (getIt.isRegistered<RemotePortalStore>())
        FutureBuilder<OwnerAnalyticsData>(
          future: getIt<RemotePortalStore>().getOwnerAnalytics(),
          builder: (context, snapshot) {
            final analytics = snapshot.data;
            if (analytics == null) {
              return const SizedBox.shrink();
            }
            return Column(
              children: [
                CashflowTrendCard(points: analytics.cashflow),
                const SizedBox(height: 14),
                VeghamDonutChart(
                  title: 'Payment Types',
                  centerLabel:
                      '${analytics.upiCount + analytics.cardCount + analytics.cashCount}',
                  segments: [
                    DonutSegment(
                      label: 'UPI',
                      value: analytics.upiCount,
                      color: AppColors.forest,
                    ),
                    DonutSegment(
                      label: 'Card',
                      value: analytics.cardCount,
                      color: colors.success,
                    ),
                    DonutSegment(
                      label: 'Cash',
                      value: analytics.cashCount,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductListCubit>();

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Products',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: () =>
                      context.push('/products/new', extra: widget.shop.id),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => _onSearchChanged(v, cubit),
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          cubit.setQuery('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          BlocBuilder<ProductListCubit, ProductListState>(
            builder: (context, state) {
              final categories =
                  state.allProducts.map((p) => p.category).toSet().toList()
                    ..sort();
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    FilterChip(
                      showCheckmark: false,
                      label: const Text('All'),
                      selected: state.availableOnly == null &&
                          state.selectedCategory == null,
                      onSelected: (_) => cubit.setAvailabilityFilter(null),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      showCheckmark: false,

                      label: const Text('Available'),
                      selected: state.availableOnly == true,
                      onSelected: (_) => cubit.setAvailabilityFilter(true),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      showCheckmark: false,

                      label: const Text('Out of Stock'),
                      selected: state.availableOnly == false,
                      onSelected: (_) => cubit.setAvailabilityFilter(false),
                    ),
                    for (final cat in categories) ...[
                      const SizedBox(width: 8),
                      FilterChip(
                        showCheckmark: false,

                        label: Text(cat),
                        selected: state.selectedCategory == cat,
                        onSelected: (selected) =>
                            cubit.setCategory(selected ? cat : null),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Expanded(
            child: BlocBuilder<ProductListCubit, ProductListState>(
              builder: (context, state) {
                if (state.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = state.filteredProducts;
                if (items.isEmpty) {
                  return EmptyState(
                    title: 'No matching products',
                    message: state.allProducts.isEmpty
                        ? 'Add your first product to populate your inventory.'
                        : 'Try clearing your search or availability filter.',
                    actionLabel: state.allProducts.isEmpty
                        ? 'Add Product'
                        : 'Clear Filters',
                    onAction: state.allProducts.isEmpty
                        ? () => context.push(
                            '/products/new',
                            extra: widget.shop.id,
                          )
                        : () {
                            _searchCtrl.clear();
                            cubit.clearFilters();
                          },
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final p = items[index];
                    return _ProductCard(
                      key: ValueKey(p.id),
                      product: p,
                      isBusy: state.busyProductIds.contains(p.id),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({super.key, required this.product, required this.isBusy});

  final Product product;
  final bool isBusy;

  List<Widget> _buildAnalyticsSection(
    BuildContext context,
    ProductListState state,
    VeghamColors colors,
  ) {
    final lowStockCount = state.allProducts
        .where((p) => p.isEffectivelyAvailable && p.quantity <= 5)
        .length;
    final healthyCount = (state.availableCount - lowStockCount).clamp(0, 99999);

    final categoryCounts = <String, int>{};
    for (final p in state.allProducts) {
      if (p.category.isEmpty) continue;
      categoryCounts[p.category] = (categoryCounts[p.category] ?? 0) + 1;
    }
    final categoryEntries = categoryCounts.entries
        .map((e) => BarEntry(label: e.key, value: e.value))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return [
      VeghamDonutChart(
        title: 'Stock Availability',
        centerLabel: '${state.totalCount}',
        segments: [
          DonutSegment(
            label: 'In Stock',
            value: healthyCount,
            color: colors.success,
          ),
          DonutSegment(
            label: 'Low Stock (≤5)',
            value: lowStockCount,
            color: colors.warning,
          ),
          DonutSegment(
            label: 'Out of Stock',
            value: state.outOfStockCount,
            color: colors.error,
          ),
        ],
      ),
      const SizedBox(height: 14),
      CategoryBarChart(
        title: 'Products by Category',
        entries: categoryEntries,
      ),
      const SizedBox(height: 14),
      if (getIt.isRegistered<RemotePortalStore>())
        FutureBuilder<OwnerAnalyticsData>(
          future: getIt<RemotePortalStore>().getOwnerAnalytics(),
          builder: (context, snapshot) {
            final analytics = snapshot.data;
            if (analytics == null) {
              return const SizedBox.shrink();
            }
            return Column(
              children: [
                CashflowTrendCard(points: analytics.cashflow),
                const SizedBox(height: 14),
                VeghamDonutChart(
                  title: 'Payment Types',
                  centerLabel:
                      '${analytics.upiCount + analytics.cardCount + analytics.cashCount}',
                  segments: [
                    DonutSegment(
                      label: 'UPI',
                      value: analytics.upiCount,
                      color: AppColors.forest,
                    ),
                    DonutSegment(
                      label: 'Card',
                      value: analytics.cardCount,
                      color: colors.success,
                    ),
                    DonutSegment(
                      label: 'Cash',
                      value: analytics.cashCount,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.veghamColors;
    final cubit = context.read<ProductListCubit>();
    final available = product.isEffectivelyAvailable;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: product.imagePath != null
                  ? (product.imagePath!.startsWith('http')
                      ? Image.network(
                          product.imagePath!,
                          headers: getIt.isRegistered<RemotePortalStore>() &&
                                  getIt<RemotePortalStore>().accessToken != null
                              ? {
                                  'Authorization':
                                      'Bearer ${getIt<RemotePortalStore>().accessToken}',
                                }
                              : null,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 60,
                            height: 60,
                            color: colors.outline.withValues(alpha: 0.35),
                            child: const Icon(Icons.inventory_2_outlined),
                          ),
                        )
                      : Image.file(
                          File(product.imagePath!),
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                        ))
                  : Container(
                      width: 60,
                      height: 60,
                      color: colors.outline.withValues(alpha: 0.35),
                      child: const Icon(Icons.inventory_2_outlined),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${product.category} • ${product.quantity} ${product.unit.label}',
                    style: TextStyle(fontSize: 12, color: colors.muted),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        MoneyFormatter.formatPaise(
                          product.offerPricePaise ?? product.sellingPricePaise,
                        ),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (product.offerPricePaise != null)
                        Text(
                          MoneyFormatter.formatPaise(product.sellingPricePaise),
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.muted,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      StatusChip(
                        label: available ? 'Available' : 'Out of Stock',
                        tone: available ? StatusTone.success : StatusTone.error,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (isBusy)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              PopupMenuButton<String>(
                onSelected: (action) async {
                  if (action == 'edit') {
                    await context.push('/products/edit', extra: product);
                  } else if (action == 'toggle') {
                    await cubit.toggleAvailability(product);
                  } else if (action == 'delete') {
                    final ok = await showConfirmActionSheet(
                      context,
                      title: 'Delete ${product.name}?',
                      message: 'This will remove the product from your shop.',
                      confirmLabel: 'Delete',
                    );
                    if (ok) await cubit.deleteProduct(product.id);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(
                    value: 'toggle',
                    child: Text(
                      product.isAvailable
                          ? 'Mark Out of Stock'
                          : 'Mark Available',
                    ),
                  ),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _ShopDetailsTab extends StatelessWidget {
  const _ShopDetailsTab({required this.shop});
  final Shop shop;

  List<Widget> _buildAnalyticsSection(
    BuildContext context,
    ProductListState state,
    VeghamColors colors,
  ) {
    final lowStockCount = state.allProducts
        .where((p) => p.isEffectivelyAvailable && p.quantity <= 5)
        .length;
    final healthyCount = (state.availableCount - lowStockCount).clamp(0, 99999);

    final categoryCounts = <String, int>{};
    for (final p in state.allProducts) {
      if (p.category.isEmpty) continue;
      categoryCounts[p.category] = (categoryCounts[p.category] ?? 0) + 1;
    }
    final categoryEntries = categoryCounts.entries
        .map((e) => BarEntry(label: e.key, value: e.value))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return [
      VeghamDonutChart(
        title: 'Stock Availability',
        centerLabel: '${state.totalCount}',
        segments: [
          DonutSegment(
            label: 'In Stock',
            value: healthyCount,
            color: colors.success,
          ),
          DonutSegment(
            label: 'Low Stock (≤5)',
            value: lowStockCount,
            color: colors.warning,
          ),
          DonutSegment(
            label: 'Out of Stock',
            value: state.outOfStockCount,
            color: colors.error,
          ),
        ],
      ),
      const SizedBox(height: 14),
      CategoryBarChart(
        title: 'Products by Category',
        entries: categoryEntries,
      ),
      const SizedBox(height: 14),
      if (getIt.isRegistered<RemotePortalStore>())
        FutureBuilder<OwnerAnalyticsData>(
          future: getIt<RemotePortalStore>().getOwnerAnalytics(),
          builder: (context, snapshot) {
            final analytics = snapshot.data;
            if (analytics == null) {
              return const SizedBox.shrink();
            }
            return Column(
              children: [
                CashflowTrendCard(points: analytics.cashflow),
                const SizedBox(height: 14),
                VeghamDonutChart(
                  title: 'Payment Types',
                  centerLabel:
                      '${analytics.upiCount + analytics.cardCount + analytics.cashCount}',
                  segments: [
                    DonutSegment(
                      label: 'UPI',
                      value: analytics.upiCount,
                      color: AppColors.forest,
                    ),
                    DonutSegment(
                      label: 'Card',
                      value: analytics.cardCount,
                      color: colors.success,
                    ),
                    DonutSegment(
                      label: 'Cash',
                      value: analytics.cashCount,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.veghamColors;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Shop Details',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (shop.photoPath != null) ...[
                    Stack(
                      children: [
                        _ShopPhotoImage(
                          photoPath: shop.photoPath,
                          width: double.infinity,
                          height: 160,
                          radius: 14,
                        ),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            onPressed: () => _pickAndUpdateShopPhoto(context, shop),
                            icon: const Icon(Icons.camera_alt_outlined, size: 16),
                            label: const Text('Edit'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ] else ...[
                    OutlinedButton.icon(
                      onPressed: () => _pickAndUpdateShopPhoto(context, shop),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Upload Shop Photo'),
                    ),
                    const SizedBox(height: 14),
                  ],
                  _DetailRow('Shop Name', shop.shopName, colors.muted),
                  _DetailRow('Owner Name', shop.ownerName, colors.muted),
                  _DetailRow('Mobile', shop.mobile, colors.muted),
                  _DetailRow('Email', shop.email, colors.muted),
                  _DetailRow('Category', shop.category, colors.muted),
                  _DetailRow('Delivery Zone', shop.zone.label, colors.muted),
                  _DetailRow('Address', shop.address, colors.muted),
                  if (shop.latitude != null && shop.longitude != null)
                    _DetailRow(
                      'GPS',
                      '${shop.latitude!.toStringAsFixed(5)}, ${shop.longitude!.toStringAsFixed(5)}',
                      colors.muted,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _pickAndUpdateShopPhoto(BuildContext context, Shop shop) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: const Text('Take Photo'),
            onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from Gallery'),
            onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) return;
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1600,
    imageQuality: 85,
  );
  if (file == null || !context.mounted) return;
  try {
    await getIt<ShopRepository>().updateShopPhoto(
      shopId: shop.id,
      localImagePath: file.path,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Shop photo updated')),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }
}

class _ShopPhotoImage extends StatelessWidget {
  const _ShopPhotoImage({
    required this.photoPath,
    required this.width,
    required this.height,
    required this.radius,
  });

  final String? photoPath;
  final double width;
  final double height;
  final double radius;

  List<Widget> _buildAnalyticsSection(
    BuildContext context,
    ProductListState state,
    VeghamColors colors,
  ) {
    final lowStockCount = state.allProducts
        .where((p) => p.isEffectivelyAvailable && p.quantity <= 5)
        .length;
    final healthyCount = (state.availableCount - lowStockCount).clamp(0, 99999);

    final categoryCounts = <String, int>{};
    for (final p in state.allProducts) {
      if (p.category.isEmpty) continue;
      categoryCounts[p.category] = (categoryCounts[p.category] ?? 0) + 1;
    }
    final categoryEntries = categoryCounts.entries
        .map((e) => BarEntry(label: e.key, value: e.value))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return [
      VeghamDonutChart(
        title: 'Stock Availability',
        centerLabel: '${state.totalCount}',
        segments: [
          DonutSegment(
            label: 'In Stock',
            value: healthyCount,
            color: colors.success,
          ),
          DonutSegment(
            label: 'Low Stock (≤5)',
            value: lowStockCount,
            color: colors.warning,
          ),
          DonutSegment(
            label: 'Out of Stock',
            value: state.outOfStockCount,
            color: colors.error,
          ),
        ],
      ),
      const SizedBox(height: 14),
      CategoryBarChart(
        title: 'Products by Category',
        entries: categoryEntries,
      ),
      const SizedBox(height: 14),
      if (getIt.isRegistered<RemotePortalStore>())
        FutureBuilder<OwnerAnalyticsData>(
          future: getIt<RemotePortalStore>().getOwnerAnalytics(),
          builder: (context, snapshot) {
            final analytics = snapshot.data;
            if (analytics == null) {
              return const SizedBox.shrink();
            }
            return Column(
              children: [
                CashflowTrendCard(points: analytics.cashflow),
                const SizedBox(height: 14),
                VeghamDonutChart(
                  title: 'Payment Types',
                  centerLabel:
                      '${analytics.upiCount + analytics.cardCount + analytics.cashCount}',
                  segments: [
                    DonutSegment(
                      label: 'UPI',
                      value: analytics.upiCount,
                      color: AppColors.forest,
                    ),
                    DonutSegment(
                      label: 'Card',
                      value: analytics.cardCount,
                      color: colors.success,
                    ),
                    DonutSegment(
                      label: 'Cash',
                      value: analytics.cashCount,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.veghamColors;
    Widget fallback() => Container(
          width: width,
          height: height,
          color: colors.outline.withValues(alpha: 0.35),
          child: const Icon(Icons.storefront_outlined),
        );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: photoPath == null
          ? fallback()
          : (photoPath!.startsWith('http')
              ? Image.network(
                  photoPath!,
                  headers: getIt.isRegistered<RemotePortalStore>() &&
                          getIt<RemotePortalStore>().accessToken != null
                      ? {
                          'Authorization':
                              'Bearer ${getIt<RemotePortalStore>().accessToken}',
                        }
                      : null,
                  width: width,
                  height: height,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback(),
                )
              : Image.file(
                  File(photoPath!),
                  width: width,
                  height: height,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback(),
                )),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value, this.mutedColor);
  final String label;
  final String value;
  final Color mutedColor;

  List<Widget> _buildAnalyticsSection(
    BuildContext context,
    ProductListState state,
    VeghamColors colors,
  ) {
    final lowStockCount = state.allProducts
        .where((p) => p.isEffectivelyAvailable && p.quantity <= 5)
        .length;
    final healthyCount = (state.availableCount - lowStockCount).clamp(0, 99999);

    final categoryCounts = <String, int>{};
    for (final p in state.allProducts) {
      if (p.category.isEmpty) continue;
      categoryCounts[p.category] = (categoryCounts[p.category] ?? 0) + 1;
    }
    final categoryEntries = categoryCounts.entries
        .map((e) => BarEntry(label: e.key, value: e.value))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return [
      VeghamDonutChart(
        title: 'Stock Availability',
        centerLabel: '${state.totalCount}',
        segments: [
          DonutSegment(
            label: 'In Stock',
            value: healthyCount,
            color: colors.success,
          ),
          DonutSegment(
            label: 'Low Stock (≤5)',
            value: lowStockCount,
            color: colors.warning,
          ),
          DonutSegment(
            label: 'Out of Stock',
            value: state.outOfStockCount,
            color: colors.error,
          ),
        ],
      ),
      const SizedBox(height: 14),
      CategoryBarChart(
        title: 'Products by Category',
        entries: categoryEntries,
      ),
      const SizedBox(height: 14),
      if (getIt.isRegistered<RemotePortalStore>())
        FutureBuilder<OwnerAnalyticsData>(
          future: getIt<RemotePortalStore>().getOwnerAnalytics(),
          builder: (context, snapshot) {
            final analytics = snapshot.data;
            if (analytics == null) {
              return const SizedBox.shrink();
            }
            return Column(
              children: [
                CashflowTrendCard(points: analytics.cashflow),
                const SizedBox(height: 14),
                VeghamDonutChart(
                  title: 'Payment Types',
                  centerLabel:
                      '${analytics.upiCount + analytics.cardCount + analytics.cashCount}',
                  segments: [
                    DonutSegment(
                      label: 'UPI',
                      value: analytics.upiCount,
                      color: AppColors.forest,
                    ),
                    DonutSegment(
                      label: 'Card',
                      value: analytics.cardCount,
                      color: colors.success,
                    ),
                    DonutSegment(
                      label: 'Cash',
                      value: analytics.cashCount,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: mutedColor),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({required this.user, required this.shop});
  final AuthUser user;
  final Shop shop;

  List<Widget> _buildAnalyticsSection(
    BuildContext context,
    ProductListState state,
    VeghamColors colors,
  ) {
    final lowStockCount = state.allProducts
        .where((p) => p.isEffectivelyAvailable && p.quantity <= 5)
        .length;
    final healthyCount = (state.availableCount - lowStockCount).clamp(0, 99999);

    final categoryCounts = <String, int>{};
    for (final p in state.allProducts) {
      if (p.category.isEmpty) continue;
      categoryCounts[p.category] = (categoryCounts[p.category] ?? 0) + 1;
    }
    final categoryEntries = categoryCounts.entries
        .map((e) => BarEntry(label: e.key, value: e.value))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return [
      VeghamDonutChart(
        title: 'Stock Availability',
        centerLabel: '${state.totalCount}',
        segments: [
          DonutSegment(
            label: 'In Stock',
            value: healthyCount,
            color: colors.success,
          ),
          DonutSegment(
            label: 'Low Stock (≤5)',
            value: lowStockCount,
            color: colors.warning,
          ),
          DonutSegment(
            label: 'Out of Stock',
            value: state.outOfStockCount,
            color: colors.error,
          ),
        ],
      ),
      const SizedBox(height: 14),
      CategoryBarChart(
        title: 'Products by Category',
        entries: categoryEntries,
      ),
      const SizedBox(height: 14),
      if (getIt.isRegistered<RemotePortalStore>())
        FutureBuilder<OwnerAnalyticsData>(
          future: getIt<RemotePortalStore>().getOwnerAnalytics(),
          builder: (context, snapshot) {
            final analytics = snapshot.data;
            if (analytics == null) {
              return const SizedBox.shrink();
            }
            return Column(
              children: [
                CashflowTrendCard(points: analytics.cashflow),
                const SizedBox(height: 14),
                VeghamDonutChart(
                  title: 'Payment Types',
                  centerLabel:
                      '${analytics.upiCount + analytics.cardCount + analytics.cashCount}',
                  segments: [
                    DonutSegment(
                      label: 'UPI',
                      value: analytics.upiCount,
                      color: AppColors.forest,
                    ),
                    DonutSegment(
                      label: 'Card',
                      value: analytics.cardCount,
                      color: colors.success,
                    ),
                    DonutSegment(
                      label: 'Cash',
                      value: analytics.cashCount,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.veghamColors;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Profile',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => _pickAndUpdateShopPhoto(context, shop),
                        child: Stack(
                          children: [
                            _ShopPhotoImage(
                              photoPath: shop.photoPath,
                              width: 56,
                              height: 56,
                              radius: 28,
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.edit,
                                  size: 12,
                                  color: AppColors.onPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(user.email,
                                style: TextStyle(color: colors.muted)),
                            if (user.mobile.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(user.mobile,
                                  style: TextStyle(color: colors.muted)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  StatusChip(
                    label: 'Shop: ${shop.status.label}',
                    tone: StatusTone.success,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Shop Details',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailRow('Shop Name', shop.shopName, colors.muted),
                  _DetailRow('Owner Name', shop.ownerName, colors.muted),
                  _DetailRow('Mobile', shop.mobile, colors.muted),
                  _DetailRow('Email', shop.email, colors.muted),
                  _DetailRow('Category', shop.category, colors.muted),
                  _DetailRow('Delivery Zone', shop.zone.label, colors.muted),
                  _DetailRow('Address', shop.address, colors.muted),
                  if (shop.latitude != null && shop.longitude != null)
                    _DetailRow(
                      'GPS',
                      '${shop.latitude!.toStringAsFixed(5)}, ${shop.longitude!.toStringAsFixed(5)}',
                      colors.muted,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => context.push(ChangePasswordPage.route),
            icon: const Icon(Icons.lock_outline),
            label: const Text('Change Password'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final ok = await showConfirmActionSheet(
                context,
                title: 'Logout?',
                message: 'You will need to sign in again to access your shop.',
                confirmLabel: 'Logout',
              );
              if (ok && context.mounted) {
                await context.read<AuthCubit>().logout();
              }
            },
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
