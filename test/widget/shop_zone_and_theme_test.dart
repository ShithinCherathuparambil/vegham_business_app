import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vegham_business_app/core/theme/app_theme.dart';
import 'package:vegham_business_app/core/theme/theme_cubit.dart';
import 'package:vegham_business_app/features/auth/domain/auth_entities.dart';
import 'package:vegham_business_app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:vegham_business_app/features/shop/domain/shop_entities.dart';
import 'package:vegham_business_app/features/shop/presentation/pages/shop_status_gate_page.dart';

class _FakeAuthRepo implements AuthRepository {
  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {}

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<AuthUser?> restoreSession() async => null;
}

void main() {
  test('ZoneOption and Shop.zoneDisplay format zone names properly', () {
    const named = ZoneOption(number: 1, name: 'Neeradu');
    const unnamed = ZoneOption(number: 2, name: 'Zone 2');
    expect(named.displayLabel, 'Zone 1 • Neeradu');
    expect(unnamed.displayLabel, 'Zone 2');

    const shopWithZoneName = Shop(
      id: 's1',
      ownerId: 'o1',
      ownerName: 'Asha',
      shopName: 'Green Valley',
      mobile: '9876543210',
      email: 'owner@vegham.com',
      category: 'Grocery',
      address: 'Main Road',
      zone: DeliveryZone.zone1,
      zoneName: 'Neeradu',
      status: ShopStatus.pending,
    );
    expect(shopWithZoneName.zoneDisplay, 'Zone 1 • Neeradu');
  });

  testWidgets('ShopStatusGatePage displays zoneDisplay and pending timeline',
      (tester) async {
    const shop = Shop(
      id: 's1',
      ownerId: 'o1',
      ownerName: 'Asha',
      shopName: 'Green Valley',
      mobile: '9876543210',
      email: 'owner@vegham.com',
      category: 'Grocery',
      address: 'Main Road',
      zone: DeliveryZone.zone1,
      zoneName: 'Neeradu',
      status: ShopStatus.pending,
    );

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthCubit(_FakeAuthRepo())),
          BlocProvider(create: (_) => ThemeCubit()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ShopStatusGatePage(shop: shop),
        ),
      ),
    );

    expect(find.text('Green Valley'), findsOneWidget);
    expect(find.text('Grocery • Zone 1 • Neeradu'), findsOneWidget);
    expect(find.text('Approval Timeline'), findsOneWidget);
  });
}
