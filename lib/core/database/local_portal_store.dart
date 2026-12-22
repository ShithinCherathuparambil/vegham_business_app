import 'dart:async';
import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../features/auth/domain/auth_entities.dart';
import '../../features/products/domain/product_entities.dart';
import '../../features/shop/domain/shop_entities.dart';

class PortalException implements Exception {
  const PortalException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Hive-backed local database for Vegham Business Portal.
/// Enforces role-based access, owner isolation, and reactive stream updates.
class LocalPortalStore
    implements AuthRepository, ShopRepository, ProductRepository {
  LocalPortalStore({Box<String>? box}) : _customBox = box;

  static const _boxName = 'vegham_portal_db';
  static const _usersKey = 'users_json';
  static const _shopsKey = 'shops_json';
  static const _productsKey = 'products_json';
  static const _sessionUserIdKey = 'session_user_id';
  static const _uuid = Uuid();

  final Box<String>? _customBox;
  late Box<String> _box;
  bool _initialized = false;

  final _shopController = StreamController<void>.broadcast();
  final _productController = StreamController<void>.broadcast();

  AuthUser? _currentUser;

  Future<void> init() async {
    if (_initialized) return;
    _box = _customBox ?? await Hive.openBox<String>(_boxName);
    _seedIfEmpty();
    _initialized = true;
  }

  void _seedIfEmpty() {
    if (!_box.containsKey(_usersKey)) {
      final users = [
        {
          'id': 'admin-1',
          'name': 'Vegham Admin',
          'email': 'admin@vegham.test',
          'mobile': '9000000001',
          'password': 'Admin123!',
          'role': UserRole.admin.apiValue,
          'mustChangePassword': false,
        },
        {
          'id': 'owner-1',
          'name': 'Ananya Nair',
          'email': 'owner@vegham.test',
          'mobile': '9876543210',
          'password': 'Password123!',
          'role': UserRole.shopOwner.apiValue,
          'mustChangePassword': false,
        },
      ];
      _box.put(_usersKey, jsonEncode(users));
    }

    if (!_box.containsKey(_shopsKey)) {
      final shops = [
        {
          'id': 'shop-1',
          'ownerId': 'owner-1',
          'ownerName': 'Ananya Nair',
          'shopName': 'Green Basket Organics',
          'mobile': '9876543210',
          'email': 'owner@vegham.test',
          'category': 'Groceries & Produce',
          'address': '14 MG Road, Kochi',
          'zone': 2,
          'status': ShopStatus.approved.apiValue,
          'latitude': 9.9312,
          'longitude': 76.2673,
          'gpsAccuracyMeters': 12.4,
        },
      ];
      _box.put(_shopsKey, jsonEncode(shops));
    }

    if (!_box.containsKey(_productsKey)) {
      final now = DateTime.now().toIso8601String();
      final products = [
        {
          'id': 'prod-1',
          'shopId': 'shop-1',
          'name': 'Organic Red Tomatoes',
          'category': 'Vegetables',
          'sellingPricePaise': 6000,
          'offerPricePaise': 4800,
          'unit': 'kg',
          'quantity': 25.0,
          'description': 'Farm-fresh organic tomatoes harvested daily.',
          'isAvailable': true,
          'version': 1,
          'updatedAt': now,
        },
        {
          'id': 'prod-2',
          'shopId': 'shop-1',
          'name': 'Cold-Pressed Coconut Oil',
          'category': 'Oils & Staples',
          'sellingPricePaise': 32000,
          'offerPricePaise': null,
          'unit': 'litre',
          'quantity': 12.0,
          'description': 'Unrefined virgin coconut oil in 1L bottle.',
          'isAvailable': true,
          'version': 1,
          'updatedAt': now,
        },
      ];
      _box.put(_productsKey, jsonEncode(products));
    }
  }

  List<Map<String, dynamic>> _readList(String key) {
    final raw = _box.get(key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.cast<Map<String, dynamic>>();
  }

  Future<void> _writeList(String key, List<Map<String, dynamic>> list) async {
    await _box.put(key, jsonEncode(list));
  }

  AuthUser _userFromMap(Map<String, dynamic> m) {
    return AuthUser(
      id: m['id'] as String,
      name: m['name'] as String,
      email: m['email'] as String,
      mobile: m['mobile'] as String,
      role: UserRole.fromApi(m['role'] as String),
      mustChangePassword: (m['mustChangePassword'] as bool?) ?? false,
    );
  }

  Shop _shopFromMap(Map<String, dynamic> m) {
    return Shop(
      id: m['id'] as String,
      ownerId: m['ownerId'] as String,
      ownerName: m['ownerName'] as String,
      shopName: m['shopName'] as String,
      mobile: m['mobile'] as String,
      email: m['email'] as String,
      category: m['category'] as String,
      address: m['address'] as String,
      zone: DeliveryZone.fromNumber(m['zone'] as int),
      status: ShopStatus.fromApi(m['status'] as String),
      photoPath: m['photoPath'] as String?,
      latitude: (m['latitude'] as num?)?.toDouble(),
      longitude: (m['longitude'] as num?)?.toDouble(),
      gpsAccuracyMeters: (m['gpsAccuracyMeters'] as num?)?.toDouble(),
      rejectionReason: m['rejectionReason'] as String?,
    );
  }

  Map<String, dynamic> _shopToMap(Shop s) => {
        'id': s.id,
        'ownerId': s.ownerId,
        'ownerName': s.ownerName,
        'shopName': s.shopName,
        'mobile': s.mobile,
        'email': s.email,
        'category': s.category,
        'address': s.address,
        'zone': s.zone.number,
        'status': s.status.apiValue,
        'photoPath': s.photoPath,
        'latitude': s.latitude,
        'longitude': s.longitude,
        'gpsAccuracyMeters': s.gpsAccuracyMeters,
        'rejectionReason': s.rejectionReason,
      };

  Product _productFromMap(Map<String, dynamic> m) {
    return Product(
      id: m['id'] as String,
      shopId: m['shopId'] as String,
      name: m['name'] as String,
      category: m['category'] as String,
      sellingPricePaise: m['sellingPricePaise'] as int,
      offerPricePaise: m['offerPricePaise'] as int?,
      unit: ProductUnit.fromLabel(m['unit'] as String),
      quantity: (m['quantity'] as num).toDouble(),
      description: m['description'] as String,
      isAvailable: m['isAvailable'] as bool,
      imagePath: m['imagePath'] as String?,
      version: (m['version'] as int?) ?? 1,
      updatedAt: DateTime.parse(m['updatedAt'] as String),
    );
  }

  Map<String, dynamic> _productToMap(Product p) => {
        'id': p.id,
        'shopId': p.shopId,
        'name': p.name,
        'category': p.category,
        'sellingPricePaise': p.sellingPricePaise,
        'offerPricePaise': p.offerPricePaise,
        'unit': p.unit.label,
        'quantity': p.quantity,
        'description': p.description,
        'isAvailable': p.isAvailable,
        'imagePath': p.imagePath,
        'version': p.version,
        'updatedAt': p.updatedAt.toIso8601String(),
      };

  // --- AuthRepository ---

  @override
  Future<AuthUser?> restoreSession() async {
    await init();
    final userId = _box.get(_sessionUserIdKey);
    if (userId == null) return null;
    final users = _readList(_usersKey);
    final match = users.where((u) => u['id'] == userId).firstOrNull;
    if (match == null) return null;
    _currentUser = _userFromMap(match);
    return _currentUser;
  }

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    await init();
    final normalized = email.trim().toLowerCase();
    final users = _readList(_usersKey);
    final match = users.where(
      (u) =>
          (u['email'] as String).toLowerCase() == normalized &&
          u['password'] == password,
    );
    if (match.isEmpty) {
      throw const PortalException('Invalid email or password');
    }
    final user = _userFromMap(match.first);
    _currentUser = user;
    await _box.put(_sessionUserIdKey, user.id);
    return user;
  }

  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await init();
    final user = _currentUser;
    if (user == null) throw const PortalException('Not authenticated');
    final users = _readList(_usersKey);
    final idx = users.indexWhere((u) => u['id'] == user.id);
    if (idx == -1 || users[idx]['password'] != oldPassword) {
      throw const PortalException('Current password is incorrect');
    }
    users[idx]['password'] = newPassword;
    users[idx]['mustChangePassword'] = false;
    await _writeList(_usersKey, users);
    _currentUser = user.copyWith(mustChangePassword: false);
  }

  @override
  Future<void> logout() async {
    await init();
    _currentUser = null;
    await _box.delete(_sessionUserIdKey);
  }

  // --- ShopRepository ---

  @override
  Future<List<String>> getShopCategories() async {
    return const [
      'Grocery',
      'Bakery',
      'Dairy',
      'Fruits & Vegetables',
      'Pharmacy',
    ];
  }

  @override
  Future<List<ZoneOption>> getZones() async {
    return DeliveryZone.values
        .map((z) => ZoneOption(number: z.number, name: z.label))
        .toList();
  }

  @override
  Future<Shop?> getMyShop(String ownerId) async {
    await init();
    final shops = _readList(_shopsKey);
    final match = shops.where((s) => s['ownerId'] == ownerId).firstOrNull;
    return match == null ? null : _shopFromMap(match);
  }

  @override
  Stream<Shop?> watchMyShop(String ownerId) async* {
    yield await getMyShop(ownerId);
    await for (final _ in _shopController.stream) {
      yield await getMyShop(ownerId);
    }
  }

  @override
  Future<List<Shop>> getAllShopsForAdmin() async {
    await init();
    if (_currentUser?.role != UserRole.admin) {
      throw const PortalException('Forbidden: Admin access required');
    }
    return _readList(_shopsKey).map(_shopFromMap).toList();
  }

  @override
  Future<PaginatedShops> getAdminShopsPage({
    required ShopStatus status,
    required int page,
    int limit = 15,
  }) async {
    final all = (await getAllShopsForAdmin())
        .where((s) => s.status == status)
        .toList();
    final start = (page - 1) * limit;
    if (start >= all.length) {
      return PaginatedShops(
        items: const [],
        page: page,
        total: all.length,
        hasMore: false,
      );
    }
    final end = (start + limit).clamp(0, all.length);
    return PaginatedShops(
      items: all.sublist(start, end),
      page: page,
      total: all.length,
      hasMore: end < all.length,
    );
  }

  @override
  Stream<List<Shop>> watchAllShopsForAdmin() async* {
    yield await getAllShopsForAdmin();
    await for (final _ in _shopController.stream) {
      if (_currentUser?.role == UserRole.admin) {
        yield await getAllShopsForAdmin();
      }
    }
  }

  @override
  Future<Shop> registerShop(RegistrationRequest request) async {
    await init();
    final normalizedEmail = request.email.trim().toLowerCase();
    final users = _readList(_usersKey);
    if (users.any((u) => (u['email'] as String).toLowerCase() == normalizedEmail)) {
      throw const PortalException('An account with this email already exists');
    }

    final userId = 'owner-${_uuid.v4().substring(0, 8)}';
    final shopId = 'shop-${_uuid.v4().substring(0, 8)}';

    users.add({
      'id': userId,
      'name': request.ownerName.trim(),
      'email': normalizedEmail,
      'mobile': request.mobile.trim(),
      'password': request.password,
      'role': UserRole.shopOwner.apiValue,
      'mustChangePassword': false,
    });
    await _writeList(_usersKey, users);

    final shop = Shop(
      id: shopId,
      ownerId: userId,
      ownerName: request.ownerName.trim(),
      shopName: request.shopName.trim(),
      mobile: request.mobile.trim(),
      email: normalizedEmail,
      category: request.category,
      address: request.address.trim(),
      zone: request.zone,
      status: ShopStatus.pending,
      photoPath: request.photoPath,
      latitude: request.latitude,
      longitude: request.longitude,
      gpsAccuracyMeters: request.gpsAccuracyMeters,
    );

    final shops = _readList(_shopsKey)..add(_shopToMap(shop));
    await _writeList(_shopsKey, shops);

    _currentUser = AuthUser(
      id: userId,
      name: shop.ownerName,
      email: shop.email,
      mobile: shop.mobile,
      role: UserRole.shopOwner,
    );
    await _box.put(_sessionUserIdKey, userId);
    _shopController.add(null);
    return shop;
  }

  @override
  Future<Shop> updateShopStatus({
    required String shopId,
    required ShopStatus status,
    String? rejectionReason,
    int version = 1,
  }) async {
    await init();
    if (_currentUser?.role != UserRole.admin) {
      throw const PortalException('Forbidden: Only admins can change shop status');
    }
    final shops = _readList(_shopsKey);
    final idx = shops.indexWhere((s) => s['id'] == shopId);
    if (idx == -1) throw const PortalException('Shop not found');

    final updated = _shopFromMap(shops[idx]).copyWith(
      status: status,
      rejectionReason: status == ShopStatus.rejected ? rejectionReason : null,
    );
    shops[idx] = _shopToMap(updated);
    await _writeList(_shopsKey, shops);
    _shopController.add(null);
    return updated;
  }

  @override
  Future<Shop> resubmitShop(Shop updatedShop) async {
    await init();
    if (_currentUser?.id != updatedShop.ownerId) {
      throw const PortalException('Forbidden: Cannot edit another owner shop');
    }
    final shops = _readList(_shopsKey);
    final idx = shops.indexWhere((s) => s['id'] == updatedShop.id);
    if (idx == -1) throw const PortalException('Shop not found');

    final resubmitted = updatedShop.copyWith(
      status: ShopStatus.pending,
      rejectionReason: null,
    );
    shops[idx] = _shopToMap(resubmitted);
    await _writeList(_shopsKey, shops);
    _shopController.add(null);
    return resubmitted;
  }

  @override
  Future<Shop> updateShopPhoto({
    required String shopId,
    required String localImagePath,
  }) async {
    await init();
    final shops = _readList(_shopsKey);
    final idx = shops.indexWhere((s) => s['id'] == shopId);
    if (idx == -1) throw const PortalException('Shop not found');
    final updated = _shopFromMap(shops[idx]).copyWith(photoPath: localImagePath);
    shops[idx] = _shopToMap(updated);
    await _writeList(_shopsKey, shops);
    _shopController.add(null);
    return updated;
  }

  // --- ProductRepository ---

  @override
  Future<List<String>> getProductCategories({String? parentId}) async {
    return const [
      'Fresh Produce',
      'Dairy & Bakery',
      'Beverages',
      'Snacks',
      'Personal Care',
      'Other',
    ];
  }

  Future<void> _assertShopOwnerCanMutate(String shopId) async {
    final user = _currentUser;
    if (user == null || user.role != UserRole.shopOwner) {
      throw const PortalException('Forbidden: Shop owner access required');
    }
    final shop = await getMyShop(user.id);
    if (shop == null || shop.id != shopId) {
      throw const PortalException('Forbidden: You do not own this shop');
    }
    if (shop.status != ShopStatus.approved) {
      throw const PortalException('Shop must be approved before managing products');
    }
  }

  @override
  Future<List<Product>> getProducts({
    required String shopId,
    String? query,
    String? category,
    bool? availableOnly,
  }) async {
    await init();
    var items = _readList(_productsKey)
        .map(_productFromMap)
        .where((p) => p.shopId == shopId)
        .toList();

    if (query != null && query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      items = items
          .where((p) =>
              p.name.toLowerCase().contains(q) ||
              p.category.toLowerCase().contains(q))
          .toList();
    }
    if (category != null && category.isNotEmpty) {
      items = items.where((p) => p.category == category).toList();
    }
    if (availableOnly != null) {
      items = items
          .where((p) => p.isEffectivelyAvailable == availableOnly)
          .toList();
    }
    items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return items;
  }

  @override
  Stream<List<Product>> watchProducts(String shopId) async* {
    yield await getProducts(shopId: shopId);
    await for (final _ in _productController.stream) {
      yield await getProducts(shopId: shopId);
    }
  }

  @override
  Future<ProductMetrics> getMetrics(String shopId) async {
    final items = await getProducts(shopId: shopId);
    final available = items.where((p) => p.isEffectivelyAvailable).length;
    return ProductMetrics(
      totalCount: items.length,
      availableCount: available,
      outOfStockCount: items.length - available,
    );
  }

  @override
  Future<Product> createProduct(Product product) async {
    await init();
    await _assertShopOwnerCanMutate(product.shopId);
    final created = product.copyWith(
      version: 1,
      updatedAt: DateTime.now(),
    );
    final list = _readList(_productsKey)..add(_productToMap(created));
    await _writeList(_productsKey, list);
    _productController.add(null);
    return created;
  }

  @override
  Future<Product> updateProduct(Product product) async {
    await init();
    await _assertShopOwnerCanMutate(product.shopId);
    final list = _readList(_productsKey);
    final idx = list.indexWhere(
      (p) => p['id'] == product.id && p['shopId'] == product.shopId,
    );
    if (idx == -1) throw const PortalException('Product not found');
    final currentVersion = (list[idx]['version'] as int?) ?? 1;
    if (currentVersion != product.version) {
      throw const PortalException('Product was modified; please reload');
    }
    final updated = product.copyWith(
      version: currentVersion + 1,
      updatedAt: DateTime.now(),
    );
    list[idx] = _productToMap(updated);
    await _writeList(_productsKey, list);
    _productController.add(null);
    return updated;
  }

  @override
  Future<void> deleteProduct({
    required String shopId,
    required String productId,
  }) async {
    await init();
    await _assertShopOwnerCanMutate(shopId);
    final list = _readList(_productsKey);
    list.removeWhere((p) => p['id'] == productId && p['shopId'] == shopId);
    await _writeList(_productsKey, list);
    _productController.add(null);
  }

  @override
  Future<Product> toggleAvailability({
    required String shopId,
    required String productId,
    required bool isAvailable,
  }) async {
    await init();
    await _assertShopOwnerCanMutate(shopId);
    final list = _readList(_productsKey);
    final idx = list.indexWhere(
      (p) => p['id'] == productId && p['shopId'] == shopId,
    );
    if (idx == -1) throw const PortalException('Product not found');
    final existing = _productFromMap(list[idx]);
    final updated = existing.copyWith(
      isAvailable: isAvailable,
      version: existing.version + 1,
      updatedAt: DateTime.now(),
    );
    list[idx] = _productToMap(updated);
    await _writeList(_productsKey, list);
    _productController.add(null);
    return updated;
  }
}
