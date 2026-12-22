import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Reads API endpoint paths from `.env` with fallback defaults.
abstract final class ApiEndpoints {
  static String _get(String key, String fallback) {
    if (!dotenv.isInitialized) return fallback;
    final val = dotenv.env[key];
    return (val != null && val.isNotEmpty) ? val : fallback;
  }

  static String get authLogin => _get('ENDPOINT_AUTH_LOGIN', '/auth/login');
  static String get authRegister =>
      _get('ENDPOINT_AUTH_REGISTER', '/auth/register');
  static String get authRegistrationUpload =>
      _get('ENDPOINT_AUTH_REGISTRATION_UPLOAD', '/auth/registration-upload');
  static String get authRefresh =>
      _get('ENDPOINT_AUTH_REFRESH', '/auth/refresh');
  static String get authLogout => _get('ENDPOINT_AUTH_LOGOUT', '/auth/logout');
  static String get authMe => _get('ENDPOINT_AUTH_ME', '/auth/me');
  static String get authChangePassword =>
      _get('ENDPOINT_AUTH_CHANGE_PASSWORD', '/auth/change-password');

  static String get ownerShop => _get('ENDPOINT_OWNER_SHOP', '/owner/shop');
  static String get ownerShopResubmit =>
      _get('ENDPOINT_OWNER_SHOP_RESUBMIT', '/owner/shop/resubmit');
  static String get ownerProducts =>
      _get('ENDPOINT_OWNER_PRODUCTS', '/owner/products');
  static String get ownerAnalytics =>
      _get('ENDPOINT_OWNER_ANALYTICS', '/owner/analytics');

  static String ownerProductById(String id) => '$ownerProducts/$id';

  static String get adminShops => _get('ENDPOINT_ADMIN_SHOPS', '/admin/shops');
  static String adminShopApproval(String id) => '$adminShops/$id/approval';
  static String adminShopActivation(String id) => '$adminShops/$id/activation';
  static String get adminCategories =>
      _get('ENDPOINT_ADMIN_CATEGORIES', '/admin/categories');
  static String adminCategoryById(String id) => '$adminCategories/$id';
  static String get adminZones => _get('ENDPOINT_ADMIN_ZONES', '/admin/zones');
  static String adminZoneById(String id) => '$adminZones/$id';

  static String get catalog => _get('ENDPOINT_CATALOG', '/catalog');
  static String get media => _get('ENDPOINT_MEDIA', '/media');
  static String mediaById(String id) => '$media/$id';
}
