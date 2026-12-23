import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/auth/domain/auth_entities.dart';
import '../../features/products/domain/product_entities.dart';
import '../../features/shop/domain/shop_entities.dart';
import '../database/local_portal_store.dart';
import '../widgets/vegham_charts.dart';
import 'api_endpoints.dart';
import 'token_service.dart';

class OwnerAnalyticsData {
  const OwnerAnalyticsData({
    required this.cashflow,
    required this.upiCount,
    required this.cardCount,
    required this.cashCount,
  });

  final List<CashflowPoint> cashflow;
  final int upiCount;
  final int cardCount;
  final int cashCount;
}

/// Dio-backed repository implementation for `/api/v1` on `vegham_backend`.
class RemotePortalStore
    implements AuthRepository, ShopRepository, ProductRepository {
  RemotePortalStore({
    required String baseUrl,
    Dio? dio,
    FlutterSecureStorage? secureStorage,
  }) : _storage = secureStorage ?? const FlutterSecureStorage(),
       _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: baseUrl,
               connectTimeout: const Duration(seconds: 10),
               receiveTimeout: const Duration(seconds: 15),
               headers: {'Accept': 'application/json'},
             ),
           ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_accessToken != null &&
              !options.path.endsWith('/auth/login') &&
              !options.path.endsWith('/auth/refresh') &&
              !options.path.endsWith('/auth/register')) {
            options.headers['Authorization'] = 'Bearer $_accessToken';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401 &&
              !error.requestOptions.path.endsWith('/auth/login') &&
              !error.requestOptions.path.endsWith('/auth/refresh') &&
              error.requestOptions.extra['_retried'] != true) {
            final refreshed = await _tryRefresh();
            if (refreshed) {
              error.requestOptions.extra['_retried'] = true;
              error.requestOptions.headers['Authorization'] =
                  'Bearer $_accessToken';
              final response = await _dio.fetch(error.requestOptions);
              return handler.resolve(response);
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  static const _refreshTokenKey = 'vegham_refresh_token';

  final Dio _dio;
  Dio get dio => _dio;
  final FlutterSecureStorage _storage;
  String? _accessToken;
  String? get accessToken => _accessToken;
  Future<bool>? _refreshFlight;

  final _shopController = StreamController<void>.broadcast();
  final _productController = StreamController<void>.broadcast();
  final Map<int, String> _zoneNames = {};

  Future<bool> _tryRefresh() {
    return _refreshFlight ??= () async {
      try {
        final refreshToken = await _storage.read(key: _refreshTokenKey);
        if (refreshToken == null || refreshToken.isEmpty) return false;
        final res = await _dio.post<Map<String, dynamic>>(
          ApiEndpoints.authRefresh,
          data: {'refresh_token': refreshToken},
        );
        final data = res.data?['data'] as Map<String, dynamic>?;
        if (data == null) return false;
        _accessToken = data['access_token'] as String?;
        final nextRefresh = data['refresh_token'] as String?;
        if (nextRefresh != null) {
          await _storage.write(key: _refreshTokenKey, value: nextRefresh);
        }
        return _accessToken != null;
      } catch (_) {
        return false;
      } finally {
        _refreshFlight = null;
      }
    }();
  }

  Never _rethrow(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map<String, dynamic>) {
        final err = data['error'];
        if (err is Map<String, dynamic> && err['message'] is String) {
          throw PortalException(err['message'] as String);
        }
        if (data['message'] is String) {
          throw PortalException(data['message'] as String);
        }
      }
      throw PortalException(e.message ?? 'Network error');
    }
    throw PortalException(e.toString());
  }

  AuthUser _userFromJson(Map<String, dynamic> m) {
    return AuthUser(
      id: (m['id'] ?? '').toString(),
      name: (m['name'] ?? m['owner_name'] ?? '').toString(),
      email: (m['email'] ?? '').toString(),
      mobile: (m['mobile'] ?? '').toString(),
      role: UserRole.fromApi((m['role'] ?? 'shop_owner').toString()),
      mustChangePassword: (m['must_change_password'] as bool?) ?? false,
    );
  }

  Shop _shopFromJson(Map<String, dynamic> m) {
    final rawCategory = m['category'];
    final categoryName = rawCategory is Map<String, dynamic>
        ? (rawCategory['name'] ?? '').toString()
        : (rawCategory ?? m['category_name'] ?? '').toString();
    final categoryId = rawCategory is Map<String, dynamic>
        ? rawCategory['id']?.toString()
        : m['category_id']?.toString();
    final rawOwner = m['owner'];
    final ownerName =
        (m['owner_name'] ??
                (rawOwner is Map<String, dynamic> ? rawOwner['name'] : null) ??
                '')
            .toString();
    final shopName = (m['shop_name'] ?? m['name'] ?? '').toString();
    final mobile =
        (m['mobile'] ??
                (rawOwner is Map<String, dynamic>
                    ? rawOwner['mobile']
                    : null) ??
                '')
            .toString();
    final email =
        (m['email'] ??
                (rawOwner is Map<String, dynamic> ? rawOwner['email'] : null) ??
                '')
            .toString();
    final zoneVal =
        (m['zone'] as num?)?.toInt() ??
        (m['zone_number'] as num?)?.toInt() ??
        1;

    return Shop(
      id: (m['id'] ?? '').toString(),
      ownerId: (m['owner_id'] ?? '').toString(),
      ownerName: ownerName,
      shopName: shopName,
      mobile: mobile,
      email: email,
      category: categoryName,
      categoryId: categoryId,
      address: (m['address'] ?? '').toString(),
      zone: DeliveryZone.fromNumber(zoneVal),
      zoneName: (m['zone_name'] as String?) ?? _zoneNames[zoneVal],
      status: (() {
        final raw = (m['approval_status'] ?? m['status'] ?? 'pending')
            .toString();
        final parsed = ShopStatus.fromApi(raw);
        if (parsed == ShopStatus.approved && m['is_active'] == false) {
          return ShopStatus.inactive;
        }
        return parsed;
      })(),
      photoPath: (() {
        final url = m['photo_url'] as String?;
        if (url != null && url.isNotEmpty) return url;
        final photoId = m['photo_id']?.toString();
        if (photoId != null && photoId.isNotEmpty) {
          return '${_dio.options.baseUrl}/media/$photoId';
        }
        return null;
      })(),
      latitude: (m['latitude'] as num?)?.toDouble(),
      longitude: (m['longitude'] as num?)?.toDouble(),
      gpsAccuracyMeters: (m['gps_accuracy_meters'] as num?)?.toDouble(),
      rejectionReason: m['rejection_reason'] as String?,
      version: (m['version'] as num?)?.toInt() ?? 1,
    );
  }

  Product _productFromJson(Map<String, dynamic> m) {
    final rawCategory = m['category'];
    final categoryName = rawCategory is Map<String, dynamic>
        ? (rawCategory['name'] ?? '').toString()
        : (rawCategory ?? m['category_name'] ?? '').toString();
    final categoryId = rawCategory is Map<String, dynamic>
        ? rawCategory['id']?.toString()
        : m['category_id']?.toString();
    final sellingPaise =
        (m['selling_price_minor'] as num?)?.toInt() ??
        (m['selling_price_paise'] as num?)?.toInt() ??
        (m['selling_price'] as num?)?.toInt() ??
        (m['price'] as num?)?.toInt() ??
        0;
    final offerPaise =
        (m['offer_price_minor'] as num?)?.toInt() ??
        (m['offer_price_paise'] as num?)?.toInt() ??
        (m['offer_price'] as num?)?.toInt();

    final imageId = m['image_id']?.toString();
    final imageUrl =
        m['image_url'] as String? ??
        (imageId != null && imageId.isNotEmpty
            ? '${_dio.options.baseUrl}/media/$imageId'
            : null);

    return Product(
      id: (m['id'] ?? '').toString(),
      shopId: (m['shop_id'] ?? '').toString(),
      name: (m['name'] ?? '').toString(),
      category: categoryName,
      sellingPricePaise: sellingPaise,
      offerPricePaise: offerPaise,
      unit: ProductUnit.fromLabel((m['unit'] ?? 'piece').toString()),
      quantity: double.tryParse((m['quantity'] ?? '0').toString()) ?? 0,
      description: (m['description'] ?? '').toString(),
      isAvailable:
          (m['available'] as bool?) ??
          (m['manual_available'] as bool?) ??
          (m['is_available'] as bool?) ??
          true,
      imagePath: imageUrl,
      version: (m['version'] as num?)?.toInt() ?? 1,
      updatedAt:
          DateTime.tryParse((m['updated_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  // --- AuthRepository ---

  @override
  Future<AuthUser?> restoreSession() async {
    final refreshed = await _tryRefresh();
    if (!refreshed) return null;
    try {
      final res = await _dio.get<Map<String, dynamic>>(ApiEndpoints.authMe);
      final data = res.data?['data'] as Map<String, dynamic>?;
      if (data == null) return null;
      return _userFromJson(data);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.authLogin,
        data: {'email': email.trim(), 'password': password},
      );
      final data = res.data!['data'] as Map<String, dynamic>;
      _accessToken = data['access_token'] as String?;
      final refreshToken = data['refresh_token'] as String?;
      if (refreshToken != null) {
        await _storage.write(key: _refreshTokenKey, value: refreshToken);
      }
      return _userFromJson(data['user'] as Map<String, dynamic>);
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      await _dio.post<void>(
        ApiEndpoints.authChangePassword,
        data: {'current_password': oldPassword, 'new_password': newPassword},
      );
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<void> logout() async {
    try {
      final refreshToken = await _storage.read(key: _refreshTokenKey);
      if (refreshToken != null) {
        await _dio.post<void>(
          ApiEndpoints.authLogout,
          data: {'refresh_token': refreshToken},
        );
      }
    } catch (_) {
      // Best-effort server logout; always clear local tokens.
    } finally {
      _accessToken = null;
      await TokenService().clearTokens();
      await _storage.deleteAll();
    }
  }

  // --- ShopRepository ---

  @override
  Future<List<String>> getShopCategories() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/catalog',
        queryParameters: {'kind': 'shop'},
      );
      final data = res.data?['data'];
      final List<dynamic> list = data is Map<String, dynamic>
          ? (data['shop_categories'] as List<dynamic>? ??
                data['categories'] as List<dynamic>? ??
                [])
          : (data as List<dynamic>? ?? []);
      return list
          .whereType<Map<String, dynamic>>()
          .map((e) => (e['name'] ?? '').toString())
          .where((n) => n.isNotEmpty)
          .toList();
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<List<ZoneOption>> getZones() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/zones');
      final data = res.data?['data'];
      final List<dynamic> list = data is Map<String, dynamic>
          ? ((data['data'] ?? data['zones']) as List<dynamic>? ?? [])
          : (data as List<dynamic>? ?? []);
      final zones = list
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => ZoneOption(
              number: (e['number'] as num?)?.toInt() ?? 1,
              name: (e['name'] ?? '').toString(),
            ),
          )
          .where((z) => z.name.isNotEmpty)
          .toList();
      if (zones.isNotEmpty) {
        for (final z in zones) {
          _zoneNames[z.number] = z.name;
        }
        return zones;
      }
    } catch (_) {
      // Fallback to DeliveryZone enum if /catalog?kind=zone is unavailable.
    }
    return DeliveryZone.values
        .map((z) => ZoneOption(number: z.number, name: z.label))
        .toList();
  }

  @override
  Future<Shop?> getMyShop(String ownerId) async {
    try {
      if (_zoneNames.isEmpty) await getZones();
      final res = await _dio.get<Map<String, dynamic>>(ApiEndpoints.ownerShop);
      final data = res.data?['data'] as Map<String, dynamic>?;
      return data == null ? null : _shopFromJson(data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      _rethrow(e);
    }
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
    try {
      final res = await _dio.get<Map<String, dynamic>>(ApiEndpoints.adminShops);
      final list = (res.data?['data'] as List<dynamic>? ?? []);
      return list.cast<Map<String, dynamic>>().map(_shopFromJson).toList();
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<PaginatedShops> getAdminShopsPage({
    required ShopStatus status,
    required int page,
    int limit = 15,
  }) async {
    try {
      if (_zoneNames.isEmpty) await getZones();
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.adminShops,
        queryParameters: {
          'status': status.apiValue,
          'page': page,
          'limit': limit,
        },
      );
      final list = (res.data?['data'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>()
          .map(_shopFromJson)
          .where((s) => s.status == status)
          .toList();
      final meta = res.data?['meta'] as Map<String, dynamic>?;
      final total = (meta?['total'] as num?)?.toInt() ?? list.length;
      final hasMore =
          (meta?['has_next'] as bool?) ??
          ((page * limit) < total && list.length == limit);
      return PaginatedShops(
        items: list,
        page: page,
        total: total,
        hasMore: hasMore,
      );
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Stream<List<Shop>> watchAllShopsForAdmin() async* {
    yield await getAllShopsForAdmin();
    await for (final _ in _shopController.stream) {
      yield await getAllShopsForAdmin();
    }
  }

  @override
  Future<Shop> registerShop(RegistrationRequest request) async {
    try {
      String? registrationTicket;
      String? photoId;
      if (request.photoPath != null && File(request.photoPath!).existsSync()) {
        final form = FormData.fromMap({
          'photo': await MultipartFile.fromFile(request.photoPath!),
        });
        final uploadRes = await _dio.post<Map<String, dynamic>>(
          ApiEndpoints.authRegistrationUpload,
          data: form,
        );
        final uploadData = uploadRes.data?['data'] as Map<String, dynamic>?;
        registrationTicket =
            (uploadData?['registration_ticket'] ?? uploadData?['ticket_id'])
                ?.toString();
        photoId = uploadData?['media_id']?.toString();
      }

      String? categoryId;
      final catRes = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.catalog,
        queryParameters: {'kind': 'shop'},
      );
      final catData = catRes.data?['data'];
      final List<dynamic> catList = catData is Map<String, dynamic>
          ? (catData['shop_categories'] as List<dynamic>? ??
                catData['categories'] as List<dynamic>? ??
                [])
          : (catData as List<dynamic>? ?? []);
      for (final item in catList) {
        if (item is Map<String, dynamic>) {
          final name = (item['name'] ?? '').toString().toLowerCase();
          if (name == request.category.toLowerCase()) {
            categoryId = item['id']?.toString();
            break;
          }
          categoryId ??= item['id']?.toString();
        }
      }

      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.authRegister,
        data: {
          'owner_name': request.ownerName.trim(),
          'mobile': request.mobile.trim(),
          'email': request.email.trim(),
          'password': request.password,
          'shop_name': request.shopName.trim(),
          if (categoryId != null) 'category_id': categoryId,
          'address': request.address.trim(),
          'zone': request.zone.number,
          if (photoId != null) 'photo_id': photoId,
          if (registrationTicket != null)
            'registration_ticket': registrationTicket,
          if (request.latitude != null) 'latitude': request.latitude,
          if (request.longitude != null) 'longitude': request.longitude,
        },
      );
      final data = res.data!['data'] as Map<String, dynamic>;
      if (data['access_token'] is String) {
        _accessToken = data['access_token'] as String;
      }
      if (data['refresh_token'] is String) {
        await _storage.write(
          key: _refreshTokenKey,
          value: data['refresh_token'] as String,
        );
      }
      final shopJson = (data['shop'] ?? data) as Map<String, dynamic>;
      final shop = _shopFromJson(shopJson);
      _shopController.add(null);
      return shop;
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<Shop> updateShopPhoto({
    required String shopId,
    required String localImagePath,
  }) async {
    try {
      final form = FormData.fromMap({
        'photo': await MultipartFile.fromFile(localImagePath),
        'purpose': 'shop_photo',
      });
      final mediaRes = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.media,
        data: form,
      );
      final photoId = (mediaRes.data?['data'] as Map<String, dynamic>?)?['id']
          ?.toString();
      if (photoId == null || photoId.isEmpty) {
        throw const PortalException('Failed to upload shop photo');
      }
      final res = await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.ownerShop,
        data: {'photo_id': photoId},
      );
      final shop = _shopFromJson(res.data!['data'] as Map<String, dynamic>);
      _shopController.add(null);
      return shop;
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<Shop> updateShopStatus({
    required String shopId,
    required ShopStatus status,
    String? rejectionReason,
    int version = 1,
  }) async {
    try {
      late final Response<Map<String, dynamic>> res;
      if (status == ShopStatus.approved || status == ShopStatus.rejected) {
        res = await _dio.post<Map<String, dynamic>>(
          ApiEndpoints.adminShopApproval(shopId),
          data: {
            'decision': status.apiValue,
            'version': version,
            if (rejectionReason != null) 'reason': rejectionReason,
          },
        );
      } else {
        res = await _dio.post<Map<String, dynamic>>(
          ApiEndpoints.adminShopActivation(shopId),
          data: {
            'is_active': status == ShopStatus.approved,
            'version': version,
          },
        );
      }
      final shop = _shopFromJson(res.data!['data'] as Map<String, dynamic>);
      _shopController.add(null);
      return shop;
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<Shop> resubmitShop(Shop updatedShop) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.ownerShopResubmit,
        data: {
          'shop_name': updatedShop.shopName,
          'category': updatedShop.category,
          'address': updatedShop.address,
          'zone': updatedShop.zone.number,
        },
      );
      final shop = _shopFromJson(res.data!['data'] as Map<String, dynamic>);
      _shopController.add(null);
      return shop;
    } catch (e) {
      _rethrow(e);
    }
  }

  // --- ProductRepository ---

  @override
  Future<List<String>> getProductCategories({String? parentId}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.catalog,
        queryParameters: {
          'kind': 'product',
          if (parentId != null && parentId.isNotEmpty) 'parent_id': parentId,
        },
      );
      final data = res.data?['data'];
      final List<dynamic> list = data is Map<String, dynamic>
          ? (data['product_categories'] as List<dynamic>? ??
                data['categories'] as List<dynamic>? ??
                [])
          : (data as List<dynamic>? ?? []);
      return list
          .whereType<Map<String, dynamic>>()
          .map((e) => (e['name'] ?? '').toString())
          .where((n) => n.isNotEmpty)
          .toList();
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<List<Product>> getProducts({
    required String shopId,
    String? query,
    String? category,
    bool? availableOnly,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.ownerProducts,
        queryParameters: {
          if (query != null && query.isNotEmpty) 'q': query,
          if (category != null && category.isNotEmpty) 'category': category,
          if (availableOnly != null) 'available': availableOnly,
        },
      );
      final list = (res.data?['data'] as List<dynamic>? ?? []);
      return list.cast<Map<String, dynamic>>().map(_productFromJson).toList();
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Stream<List<Product>> watchProducts(String shopId) async* {
    yield await getProducts(shopId: shopId);
    await for (final _ in _productController.stream) {
      yield await getProducts(shopId: shopId);
    }
  }

  Future<OwnerAnalyticsData> getOwnerAnalytics() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.ownerAnalytics,
      );
      final data = res.data?['data'] as Map<String, dynamic>? ?? {};
      final rawCashflow = (data['cashflow'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => CashflowPoint(
              day: (e['day'] ?? '').toString(),
              inflowMinor: (e['inflow_minor'] as num?)?.toInt() ?? 0,
              outflowMinor: (e['outflow_minor'] as num?)?.toInt() ?? 0,
            ),
          )
          .toList();
      final pt = data['payment_types'] as Map<String, dynamic>? ?? {};
      return OwnerAnalyticsData(
        cashflow: rawCashflow,
        upiCount: (pt['upi'] as num?)?.toInt() ?? 0,
        cardCount: (pt['card'] as num?)?.toInt() ?? 0,
        cashCount: (pt['cash'] as num?)?.toInt() ?? 0,
      );
    } catch (e) {
      _rethrow(e);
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
    try {
      String? categoryId;
      final catRes = await _dio.get<Map<String, dynamic>>(
        '/catalog',
        queryParameters: {'kind': 'product'},
      );
      final catData = catRes.data?['data'];
      final List<dynamic> catList = catData is Map<String, dynamic>
          ? (catData['product_categories'] as List<dynamic>? ??
                catData['categories'] as List<dynamic>? ??
                [])
          : (catData as List<dynamic>? ?? []);
      for (final item in catList) {
        if (item is Map<String, dynamic>) {
          final name = (item['name'] ?? '').toString().toLowerCase();
          if (name == product.category.toLowerCase()) {
            categoryId = item['id']?.toString();
            break;
          }
          categoryId ??= item['id']?.toString();
        }
      }

      String? imageId;
      if (product.imagePath != null && File(product.imagePath!).existsSync()) {
        final form = FormData.fromMap({
          'file': await MultipartFile.fromFile(product.imagePath!),
          'purpose': 'product_image',
        });
        final mediaRes = await _dio.post<Map<String, dynamic>>(
          '/media',
          data: form,
        );
        imageId = (mediaRes.data?['data'] as Map<String, dynamic>?)?['id']
            ?.toString();
      }

      final qtyStr = product.unit == ProductUnit.piece
          ? product.quantity.toInt().toString()
          : product.quantity.toString();

      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.ownerProducts,
        data: {
          'name': product.name,
          if (categoryId != null) 'category_id': categoryId,
          if (imageId != null) 'image_id': imageId,
          'selling_price_minor': product.sellingPricePaise,
          if (product.offerPricePaise != null)
            'offer_price_minor': product.offerPricePaise,
          'unit': product.unit.label,
          'quantity': qtyStr,
          'description': product.description,
          'manual_available': product.isAvailable,
        },
      );
      final created = _productFromJson(
        res.data!['data'] as Map<String, dynamic>,
      );
      _productController.add(null);
      return created;
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<Product> updateProduct(Product product) async {
    try {
      String? imageId;
      if (product.imagePath != null && File(product.imagePath!).existsSync()) {
        final form = FormData.fromMap({
          'file': await MultipartFile.fromFile(product.imagePath!),
          'purpose': 'product_image',
        });
        final mediaRes = await _dio.post<Map<String, dynamic>>(
          '/media',
          data: form,
        );
        imageId = (mediaRes.data?['data'] as Map<String, dynamic>?)?['id']
            ?.toString();
      }

      final res = await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.ownerProductById(product.id),
        data: {
          'name': product.name,
          'category': product.category,
          if (imageId != null) 'image_id': imageId,
          'selling_price_paise': product.sellingPricePaise,
          'offer_price_paise': product.offerPricePaise,
          'unit': product.unit.label,
          'quantity': product.quantity.toString(),
          'description': product.description,
          'is_available': product.isAvailable,
          'version': product.version,
        },
      );
      final updated = _productFromJson(
        res.data!['data'] as Map<String, dynamic>,
      );
      _productController.add(null);
      return updated;
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<void> deleteProduct({
    required String shopId,
    required String productId,
  }) async {
    try {
      await _dio.delete<void>(ApiEndpoints.ownerProductById(productId));
      _productController.add(null);
    } catch (e) {
      _rethrow(e);
    }
  }

  @override
  Future<Product> toggleAvailability({
    required String shopId,
    required String productId,
    required bool isAvailable,
  }) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.ownerProductById(productId),
        data: {'is_available': isAvailable},
      );
      final updated = _productFromJson(
        res.data!['data'] as Map<String, dynamic>,
      );
      _productController.add(null);
      return updated;
    } catch (e) {
      _rethrow(e);
    }
  }
}
