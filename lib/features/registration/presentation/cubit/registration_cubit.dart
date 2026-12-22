import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../../../auth/domain/auth_entities.dart';
import '../../../shop/domain/shop_entities.dart';

class RegistrationState extends Equatable {
  const RegistrationState({
    this.step = 0,
    this.ownerName = '',
    this.mobile = '',
    this.email = '',
    this.password = '',
    this.shopName = '',
    this.category = '',
    this.shopCategories = const [],
    this.zones = const [],
    this.address = '',
    this.zone = DeliveryZone.zone1,
    this.photoPath,
    this.latitude,
    this.longitude,
    this.gpsAccuracyMeters,
    this.isCapturingGps = false,
    this.gpsError,
    this.isSubmitting = false,
    this.errorMessage,
    this.registeredShop,
  });

  final int step;
  final String ownerName;
  final String mobile;
  final String email;
  final String password;
  final String shopName;
  final String category;
  final List<String> shopCategories;
  final List<ZoneOption> zones;
  final String address;
  final DeliveryZone zone;
  final String? photoPath;
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracyMeters;
  final bool isCapturingGps;
  final String? gpsError;
  final bool isSubmitting;
  final String? errorMessage;
  final Shop? registeredShop;

  bool get isDirty =>
      ownerName.isNotEmpty ||
      mobile.isNotEmpty ||
      email.isNotEmpty ||
      shopName.isNotEmpty ||
      address.isNotEmpty ||
      photoPath != null ||
      latitude != null;

  RegistrationState copyWith({
    int? step,
    String? ownerName,
    String? mobile,
    String? email,
    String? password,
    String? shopName,
    String? category,
    List<String>? shopCategories,
    List<ZoneOption>? zones,
    String? address,
    DeliveryZone? zone,
    String? photoPath,
    bool clearPhoto = false,
    double? latitude,
    double? longitude,
    double? gpsAccuracyMeters,
    bool? isCapturingGps,
    String? gpsError,
    bool clearGpsError = false,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    Shop? registeredShop,
  }) {
    return RegistrationState(
      step: step ?? this.step,
      ownerName: ownerName ?? this.ownerName,
      mobile: mobile ?? this.mobile,
      email: email ?? this.email,
      password: password ?? this.password,
      shopName: shopName ?? this.shopName,
      category: category ?? this.category,
      shopCategories: shopCategories ?? this.shopCategories,
      zones: zones ?? this.zones,
      address: address ?? this.address,
      zone: zone ?? this.zone,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      gpsAccuracyMeters: gpsAccuracyMeters ?? this.gpsAccuracyMeters,
      isCapturingGps: isCapturingGps ?? this.isCapturingGps,
      gpsError: clearGpsError ? null : (gpsError ?? this.gpsError),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      registeredShop: registeredShop ?? this.registeredShop,
    );
  }

  @override
  List<Object?> get props => [
        step,
        ownerName,
        mobile,
        email,
        password,
        shopName,
        category,
        shopCategories,
        zones,
        address,
        zone,
        photoPath,
        latitude,
        longitude,
        gpsAccuracyMeters,
        isCapturingGps,
        gpsError,
        isSubmitting,
        errorMessage,
        registeredShop,
      ];
}

class RegistrationCubit extends Cubit<RegistrationState> {
  RegistrationCubit(this._shopRepository, {ImagePicker? picker})
      : _picker = picker ?? ImagePicker(),
        super(const RegistrationState());

  final ShopRepository _shopRepository;
  final ImagePicker _picker;

  static const categories = [
    'Groceries & Produce',
    'Dairy & Bakery',
    'Meat & Seafood',
    'Pharmacy & Wellness',
    'Electronics & Accessories',
    'General Store',
  ];

  Future<void> loadShopCategories() async {
    try {
      final cats = await _shopRepository.getShopCategories();
      final zones = await _shopRepository.getZones();
      emit(state.copyWith(
        shopCategories: cats.isNotEmpty ? cats : categories,
        zones: zones,
        category: state.category.isEmpty
            ? (cats.isNotEmpty ? cats.first : categories.first)
            : state.category,
      ));
    } catch (_) {
      emit(state.copyWith(
        shopCategories: categories,
        category: state.category.isEmpty ? categories.first : state.category,
      ));
    }
  }

  void setStep(int step) => emit(state.copyWith(step: step, clearError: true));

  void updateOwner({
    String? ownerName,
    String? mobile,
    String? email,
    String? password,
  }) {
    emit(state.copyWith(
      ownerName: ownerName,
      mobile: mobile,
      email: email,
      password: password,
      clearError: true,
    ));
  }

  void updateShop({
    String? shopName,
    String? category,
    List<String>? shopCategories,
    List<ZoneOption>? zones,
    String? address,
    DeliveryZone? zone,
  }) {
    emit(state.copyWith(
      shopName: shopName,
      category: category,
      address: address,
      zone: zone,
      clearError: true,
    ));
  }

  Future<void> pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file != null) {
        emit(state.copyWith(photoPath: file.path, clearError: true));
      }
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Unable to pick image: $e'));
    }
  }

  void removePhoto() => emit(state.copyWith(clearPhoto: true));

  void setLocation(double latitude, double longitude) {
    emit(state.copyWith(
      latitude: latitude,
      longitude: longitude,
      clearGpsError: true,
    ));
  }

  Future<void> captureGps() async {
    emit(state.copyWith(isCapturingGps: true, clearGpsError: true));
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        emit(state.copyWith(
          isCapturingGps: false,
          gpsError: 'Location services are disabled. Please enable GPS.',
        ));
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        emit(state.copyWith(
          isCapturingGps: false,
          gpsError: 'Location permission denied. Enable it in system settings.',
        ));
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      emit(state.copyWith(
        isCapturingGps: false,
        latitude: pos.latitude,
        longitude: pos.longitude,
        gpsAccuracyMeters: pos.accuracy,
      ));
    } catch (e) {
      emit(state.copyWith(
        isCapturingGps: false,
        gpsError: 'Could not capture GPS location: $e',
      ));
    }
  }

  Future<AuthUser?> submit() async {
    if (state.isSubmitting) return null;
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final shop = await _shopRepository.registerShop(
        RegistrationRequest(
          ownerName: state.ownerName,
          mobile: state.mobile,
          email: state.email,
          password: state.password,
          shopName: state.shopName,
          category: state.category,
          address: state.address,
          zone: state.zone,
          photoPath: state.photoPath,
          latitude: state.latitude,
          longitude: state.longitude,
          gpsAccuracyMeters: state.gpsAccuracyMeters,
        ),
      );
      emit(state.copyWith(isSubmitting: false, registeredShop: shop));
      return AuthUser(
        id: shop.ownerId,
        name: shop.ownerName,
        email: shop.email,
        mobile: shop.mobile,
        role: UserRole.shopOwner,
      );
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.toString()));
      return null;
    }
  }
}
