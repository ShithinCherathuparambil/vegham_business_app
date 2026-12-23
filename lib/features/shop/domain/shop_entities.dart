import 'package:equatable/equatable.dart';

enum ShopStatus {
  pending('pending', 'Pending Approval'),
  approved('approved', 'Active'),
  rejected('rejected', 'Rejected'),
  inactive('inactive', 'Inactive');

  const ShopStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static ShopStatus fromApi(String value) {
    return ShopStatus.values.firstWhere(
      (s) => s.apiValue == value,
      orElse: () => ShopStatus.pending,
    );
  }
}

enum DeliveryZone {
  zone1(1, 'Zone 1'),
  zone2(2, 'Zone 2'),
  zone3(3, 'Zone 3'),
  zone4(4, 'Zone 4'),
  zone5(5, 'Zone 5'),
  zone6(6, 'Zone 6');

  const DeliveryZone(this.number, this.label);
  final int number;
  final String label;

  static DeliveryZone fromNumber(int number) {
    return DeliveryZone.values.firstWhere(
      (z) => z.number == number,
      orElse: () => DeliveryZone.zone1,
    );
  }
}

class Shop extends Equatable {
  const Shop({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.shopName,
    required this.mobile,
    required this.email,
    required this.category,
    this.categoryId,
    required this.address,
    required this.zone,
    this.zoneName,
    required this.status,
    this.photoPath,
    this.latitude,
    this.longitude,
    this.gpsAccuracyMeters,
    this.rejectionReason,
    this.version = 1,
  });

  final String id;
  final String ownerId;
  final String ownerName;
  final String shopName;
  final String mobile;
  final String email;
  final String category;
  final String? categoryId;
  final String address;
  final DeliveryZone zone;
  final String? zoneName;
  final ShopStatus status;

  String get zoneDisplay => (zoneName != null && zoneName!.isNotEmpty)
      ? 'Zone ${zone.number} • $zoneName'
      : zone.label;
  final String? photoPath;
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracyMeters;
  final String? rejectionReason;
  final int version;

  Shop copyWith({
    String? ownerName,
    String? shopName,
    String? mobile,
    String? email,
    String? category,
    String? address,
    DeliveryZone? zone,
    ShopStatus? status,
    String? photoPath,
    double? latitude,
    double? longitude,
    double? gpsAccuracyMeters,
    String? rejectionReason,
    int? version,
  }) {
    return Shop(
      id: id,
      ownerId: ownerId,
      ownerName: ownerName ?? this.ownerName,
      shopName: shopName ?? this.shopName,
      mobile: mobile ?? this.mobile,
      email: email ?? this.email,
      category: category ?? this.category,
      address: address ?? this.address,
      zone: zone ?? this.zone,
      status: status ?? this.status,
      photoPath: photoPath ?? this.photoPath,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      gpsAccuracyMeters: gpsAccuracyMeters ?? this.gpsAccuracyMeters,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      version: version ?? this.version,
    );
  }

  @override
  List<Object?> get props => [
        id,
        ownerId,
        ownerName,
        shopName,
        mobile,
        email,
        category,
        address,
        zone,
        status,
        photoPath,
        latitude,
        longitude,
        gpsAccuracyMeters,
        rejectionReason,
      ];
}

class RegistrationRequest {
  const RegistrationRequest({
    required this.ownerName,
    required this.mobile,
    required this.email,
    required this.password,
    required this.shopName,
    required this.category,
    this.categoryId,
    required this.address,
    required this.zone,
    this.photoPath,
    this.latitude,
    this.longitude,
    this.gpsAccuracyMeters,
  });

  final String ownerName;
  final String mobile;
  final String email;
  final String password;
  final String shopName;
  final String category;
  final String? categoryId;
  final String address;
  final DeliveryZone zone;
  final String? photoPath;
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracyMeters;
}

class PaginatedShops {
  const PaginatedShops({
    required this.items,
    required this.page,
    required this.total,
    required this.hasMore,
  });

  final List<Shop> items;
  final int page;
  final int total;
  final bool hasMore;
}

class ZoneOption extends Equatable {
  const ZoneOption({required this.number, required this.name});

  final int number;
  final String name;

  String get displayLabel =>
      name == 'Zone $number' ? name : 'Zone $number • $name';

  @override
  List<Object?> get props => [number, name];
}

abstract interface class ShopRepository {
  Future<List<String>> getShopCategories();
  Future<List<ZoneOption>> getZones();
  Future<Shop?> getMyShop(String ownerId);
  Stream<Shop?> watchMyShop(String ownerId);
  Future<List<Shop>> getAllShopsForAdmin();
  Future<PaginatedShops> getAdminShopsPage({
    required ShopStatus status,
    required int page,
    int limit = 15,
  });
  Stream<List<Shop>> watchAllShopsForAdmin();
  Future<Shop> registerShop(RegistrationRequest request);
  Future<Shop> updateShopStatus({
    required String shopId,
    required ShopStatus status,
    String? rejectionReason,
    int version = 1,
  });
  Future<Shop> resubmitShop(Shop updatedShop);
  Future<Shop> updateShopPhoto({
    required String shopId,
    required String localImagePath,
  });
}
