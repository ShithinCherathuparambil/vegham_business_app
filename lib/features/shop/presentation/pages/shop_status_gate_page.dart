import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/vegham_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../domain/shop_entities.dart';
import '../cubit/shop_status_cubit.dart';

class ShopStatusGatePage extends StatelessWidget {
  const ShopStatusGatePage({super.key, required this.shop});

  final Shop shop;

  @override
  Widget build(BuildContext context) {
    final colors = context.veghamColors;
    final (StatusTone tone, String headline, String description) =
        switch (shop.status) {
      ShopStatus.pending => (
          StatusTone.warning,
          'Your shop is under review',
          'An admin will verify your shop details and approve your account. '
              'This screen updates automatically.',
        ),
      ShopStatus.rejected => (
          StatusTone.error,
          'Registration needs updates',
          shop.rejectionReason ??
              'Your shop registration was rejected. Update your details and resubmit.',
        ),
      ShopStatus.inactive => (
          StatusTone.neutral,
          'Shop is currently inactive',
          'Product management is paused while your shop is inactive. '
              'Contact admin or refresh status.',
        ),
      ShopStatus.approved => (
          StatusTone.success,
          'Shop approved',
          'Redirecting to your dashboard...',
        ),
    };

    return Scaffold(
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                color: AppColors.forest,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const VeghamWordmark(light: true, fontSize: 18),
                    const SizedBox(height: 16),
                    Text(
                      shop.shopName.isNotEmpty
                          ? shop.shopName
                          : 'Unnamed Shop',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurfaceDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (shop.ownerName.isNotEmpty) shop.ownerName,
                        shop.category,
                        shop.zone.label,
                      ].where((e) => e.isNotEmpty).join(' • '),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.mutedDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    StatusChip(label: shop.status.label, tone: tone),
                  ],
                ),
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
                          'You will need to sign in again to check your shop status.',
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
        title: const VeghamWordmark(fontSize: 18),
        actions: [
          IconButton(
            tooltip: 'Refresh status',
            onPressed: () => context.read<ShopStatusCubit>().refresh(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StatusChip(label: shop.status.label, tone: tone),
                        const SizedBox(height: 14),
                        Text(
                          shop.shopName,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${shop.category} • ${shop.zoneDisplay}',
                          style: TextStyle(fontSize: 14, color: colors.muted),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          headline,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          description,
                          style: TextStyle(fontSize: 14, color: colors.muted),
                        ),
                        if (shop.status == ShopStatus.rejected) ...[
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: () =>
                                context.read<ShopStatusCubit>().resubmit(shop),
                            child: const Text('Resubmit for Approval'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (shop.status == ShopStatus.pending) ...[
                  const SizedBox(height: 16),
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Approval Timeline',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 12),
                          _TimelineRow(
                            label: 'Registration submitted',
                            done: true,
                          ),
                          _TimelineRow(
                            label: 'Admin verification in progress',
                            done: false,
                          ),
                          _TimelineRow(
                            label: 'Shop activated for products',
                            done: false,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.label, required this.done});
  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final colors = context.veghamColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: done ? colors.success : colors.muted,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: done ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
