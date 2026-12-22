import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/vegham_widgets.dart';
import '../../features/admin/presentation/pages/admin_shops_page.dart';
import '../../features/auth/domain/auth_entities.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/auth/presentation/pages/change_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/dashboard/presentation/pages/owner_shell_page.dart';
import '../../features/products/domain/product_entities.dart';
import '../../features/products/presentation/pages/product_form_page.dart';
import '../../features/registration/presentation/pages/registration_wizard_page.dart';
import '../../features/shop/domain/shop_entities.dart';
import '../../features/shop/presentation/cubit/shop_status_cubit.dart';
import '../../features/shop/presentation/pages/shop_status_gate_page.dart';
import '../../features/splash/presentation/pages/splash_page.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      name: 'portal',
      path: '/',
      builder: (context, state) => const _PortalGate(),
    ),
    GoRoute(
      path: ChangePasswordPage.route,
      builder: (context, state) => const ChangePasswordPage(),
    ),
    GoRoute(
      path: RegistrationWizardPage.route,
      builder: (context, state) => const RegistrationWizardPage(),
    ),
    GoRoute(
      path: '/products/new',
      builder: (context, state) {
        final shopId = state.extra as String;
        return ProductFormPage(shopId: shopId);
      },
    ),
    GoRoute(
      path: '/products/edit',
      builder: (context, state) {
        final product = state.extra as Product;
        return ProductFormPage(
          shopId: product.shopId,
          existingProduct: product,
        );
      },
    ),
  ],
);

class _PortalGate extends StatelessWidget {
  const _PortalGate();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, authState) {
        if (authState is AuthAuthenticated &&
            authState.user.role == UserRole.shopOwner &&
            !authState.user.mustChangePassword) {
          context.read<ShopStatusCubit>().watchOwnerShop(authState.user.id);
        } else if (authState is AuthUnauthenticated) {
          context.read<ShopStatusCubit>().clear();
        }
      },
      builder: (context, authState) {
        if (authState is AuthBootstrapping) {
          return const SplashPage();
        }
        if (authState is AuthUnauthenticated) {
          return const LoginPage();
        }
        final user = (authState as AuthAuthenticated).user;
        if (user.mustChangePassword) {
          return const ChangePasswordPage(isForced: true);
        }
        if (user.role == UserRole.admin) {
          return const AdminShopsPage();
        }

        return BlocBuilder<ShopStatusCubit, ShopStatusState>(
          builder: (context, shopState) {
            if (shopState is ShopStatusLoading) {
              return const SplashPage();
            }
            if (shopState is ShopStatusError) {
              return Scaffold(
                body: ErrorState(
                  message: shopState.message,
                  onRetry: () => context.read<ShopStatusCubit>().refresh(),
                ),
              );
            }
            if (shopState is ShopStatusLoaded) {
              final shop = shopState.shop;
              if (shop == null) {
                return const RegistrationWizardPage();
              }
              if (shop.status == ShopStatus.approved) {
                return OwnerShellPage(
                  key: ValueKey('${user.id}_${shop.id}'),
                  shop: shop,
                  user: user,
                );
              }
              return ShopStatusGatePage(shop: shop);
            }
            if (shopState is ShopStatusError) {
              return Scaffold(
                body: ErrorState(
                  message: shopState.message,
                  onRetry: () => context.read<ShopStatusCubit>().refresh(),
                ),
              );
            }
            return const SplashPage();
          },
        );
      },
    );
  }
}
