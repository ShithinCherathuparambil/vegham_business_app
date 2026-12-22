import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vegham_business_app/features/auth/domain/auth_entities.dart';
import 'package:vegham_business_app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:vegham_business_app/features/products/domain/product_entities.dart';
import 'package:vegham_business_app/features/products/presentation/cubit/product_list_cubit.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockProductRepository extends Mock implements ProductRepository {}

void main() {
  group('AuthCubit', () {
    late MockAuthRepository authRepo;
    const owner = AuthUser(
      id: 'owner-1',
      name: 'Ananya',
      email: 'owner@vegham.test',
      mobile: '9876543210',
      role: UserRole.shopOwner,
    );

    setUp(() {
      authRepo = MockAuthRepository();
    });

    blocTest<AuthCubit, AuthState>(
      'emits AuthAuthenticated when restoreSession returns a user',
      build: () {
        when(() => authRepo.restoreSession()).thenAnswer((_) async => owner);
        return AuthCubit(authRepo);
      },
      act: (cubit) => cubit.bootstrap(),
      expect: () => [
        const AuthBootstrapping(),
        const AuthAuthenticated(owner),
      ],
    );

    blocTest<AuthCubit, AuthState>(
      'emits AuthUnauthenticated when login fails',
      build: () {
        when(() => authRepo.login(
              email: 'bad@vegham.test',
              password: 'wrong',
            )).thenThrow(Exception('Invalid credentials'));
        return AuthCubit(authRepo);
      },
      act: (cubit) => cubit.login(email: 'bad@vegham.test', password: 'wrong'),
      expect: () => [
        isA<AuthUnauthenticated>(),
      ],
    );
  });

  group('ProductListCubit', () {
    late MockProductRepository productRepo;
    final sampleProduct = Product(
      id: 'p1',
      shopId: 's1',
      name: 'Tomatoes',
      category: 'Vegetables',
      sellingPricePaise: 5000,
      unit: ProductUnit.kg,
      quantity: 10,
      description: 'Fresh',
      isAvailable: true,
      updatedAt: DateTime(2026, 1, 1),
    );

    setUp(() {
      productRepo = MockProductRepository();
    });

    blocTest<ProductListCubit, ProductListState>(
      'filters products by query and category',
      build: () {
        when(() => productRepo.watchProducts('s1'))
            .thenAnswer((_) => Stream.value([sampleProduct]));
        return ProductListCubit(productRepo);
      },
      act: (cubit) async {
        await cubit.watchShop('s1');
        cubit.setQuery('tom');
        cubit.setCategory('Vegetables');
      },
      verify: (cubit) {
        expect(cubit.state.filteredProducts.length, 1);
        expect(cubit.state.totalCount, 1);
      },
    );
  });
}
