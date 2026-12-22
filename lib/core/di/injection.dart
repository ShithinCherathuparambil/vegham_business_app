import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get_it/get_it.dart';

import '../../features/auth/domain/auth_entities.dart';
import '../../features/products/domain/product_entities.dart';
import '../../features/shop/domain/shop_entities.dart';
import '../database/local_portal_store.dart';
import '../network/dio_configuration.dart';
import '../network/remote_portal_store.dart';
import '../network/token_service.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  const defineUrl = String.fromEnvironment('API_BASE_URL');
  final envUrl = dotenv.isInitialized ? dotenv.env['API_BASE_URL'] : null;
  final useLocal =
      (dotenv.isInitialized ? dotenv.env['USE_LOCAL_STORE'] : null) == 'true';

  if (useLocal) {
    final store = LocalPortalStore();
    await store.init();
    getIt
      ..registerSingleton<AuthRepository>(store)
      ..registerSingleton<ShopRepository>(store)
      ..registerSingleton<ProductRepository>(store);
    return;
  }

  final defaultHost = Platform.isAndroid ? '10.0.2.2' : 'localhost';
  var baseUrl = defineUrl.isNotEmpty
      ? defineUrl
      : (envUrl != null && envUrl.isNotEmpty
          ? envUrl
          : 'http://$defaultHost:8080/api/v1');
  if (!Platform.isAndroid && baseUrl.contains('10.0.2.2')) {
    baseUrl = baseUrl.replaceAll('10.0.2.2', 'localhost');
  }

  final remote = RemotePortalStore(
    baseUrl: baseUrl,
    dio: DioModule().createDio(baseUrl: baseUrl),
  );
  getIt
    ..registerSingleton<TokenService>(TokenService())
    ..registerSingleton<RemotePortalStore>(remote)
    ..registerSingleton<AuthRepository>(remote)
    ..registerSingleton<ShopRepository>(remote)
    ..registerSingleton<ProductRepository>(remote);
}
