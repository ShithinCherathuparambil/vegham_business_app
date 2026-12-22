import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/product_entities.dart';

class ProductListState extends Equatable {
  const ProductListState({
    this.isLoading = true,
    this.allProducts = const [],
    this.query = '',
    this.selectedCategory,
    this.availableOnly,
    this.busyProductIds = const {},
    this.errorMessage,
  });

  final bool isLoading;
  final List<Product> allProducts;
  final String query;
  final String? selectedCategory;
  final bool? availableOnly;
  final Set<String> busyProductIds;
  final String? errorMessage;

  List<Product> get filteredProducts {
    var items = allProducts;
    if (query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      items = items
          .where((p) =>
              p.name.toLowerCase().contains(q) ||
              p.category.toLowerCase().contains(q))
          .toList();
    }
    if (selectedCategory != null && selectedCategory!.isNotEmpty) {
      items = items.where((p) => p.category == selectedCategory).toList();
    }
    if (availableOnly != null) {
      items = items
          .where((p) => p.isEffectivelyAvailable == availableOnly)
          .toList();
    }
    return items;
  }

  int get totalCount => allProducts.length;
  int get availableCount =>
      allProducts.where((p) => p.isEffectivelyAvailable).length;
  int get outOfStockCount => totalCount - availableCount;

  ProductListState copyWith({
    bool? isLoading,
    List<Product>? allProducts,
    String? query,
    String? selectedCategory,
    bool clearCategory = false,
    bool? availableOnly,
    bool clearAvailableOnly = false,
    Set<String>? busyProductIds,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProductListState(
      isLoading: isLoading ?? this.isLoading,
      allProducts: allProducts ?? this.allProducts,
      query: query ?? this.query,
      selectedCategory: clearCategory
          ? null
          : (selectedCategory ?? this.selectedCategory),
      availableOnly:
          clearAvailableOnly ? null : (availableOnly ?? this.availableOnly),
      busyProductIds: busyProductIds ?? this.busyProductIds,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        allProducts,
        query,
        selectedCategory,
        availableOnly,
        busyProductIds,
        errorMessage,
      ];
}

class ProductListCubit extends Cubit<ProductListState> {
  ProductListCubit(this._repository) : super(const ProductListState());

  final ProductRepository _repository;
  StreamSubscription<List<Product>>? _sub;
  String? _shopId;

  Future<void> watchShop(String shopId) async {
    if (_shopId == shopId && _sub != null) return;
    _shopId = shopId;
    await _sub?.cancel();
    emit(state.copyWith(isLoading: true, clearError: true));
    _sub = _repository.watchProducts(shopId).listen(
      (items) => emit(state.copyWith(isLoading: false, allProducts: items)),
      onError: (e) => emit(
        state.copyWith(isLoading: false, errorMessage: e.toString()),
      ),
    );
  }

  Future<void> _fetchFiltered() async {
    final shopId = _shopId;
    if (shopId == null) return;
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final items = await _repository.getProducts(
        shopId: shopId,
        query: state.query,
        category: state.selectedCategory,
        availableOnly: state.availableOnly,
      );
      emit(state.copyWith(isLoading: false, allProducts: items));
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  void setQuery(String query) {
    emit(state.copyWith(query: query));
    _fetchFiltered();
  }

  void setCategory(String? category) {
    if (category == null) {
      emit(state.copyWith(clearCategory: true));
    } else {
      emit(state.copyWith(selectedCategory: category, clearAvailableOnly: true));
    }
    _fetchFiltered();
  }

  void setAvailabilityFilter(bool? availableOnly) {
    if (availableOnly == null) {
      emit(state.copyWith(clearAvailableOnly: true, clearCategory: true));
    } else {
      emit(state.copyWith(availableOnly: availableOnly, clearCategory: true));
    }
    _fetchFiltered();
  }

  void clearFilters() {
    emit(state.copyWith(
      query: '',
      clearCategory: true,
      clearAvailableOnly: true,
    ));
    _fetchFiltered();
  }

  Future<void> toggleAvailability(Product product) async {
    final shopId = _shopId;
    if (shopId == null) return;
    final busy = {...state.busyProductIds, product.id};
    emit(state.copyWith(busyProductIds: busy, clearError: true));
    try {
      await _repository.toggleAvailability(
        shopId: shopId,
        productId: product.id,
        isAvailable: !product.isAvailable,
      );
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    } finally {
      final nextBusy = {...state.busyProductIds}..remove(product.id);
      emit(state.copyWith(busyProductIds: nextBusy));
    }
  }

  Future<void> deleteProduct(String productId) async {
    final shopId = _shopId;
    if (shopId == null) return;
    final busy = {...state.busyProductIds, productId};
    emit(state.copyWith(busyProductIds: busy, clearError: true));
    try {
      await _repository.deleteProduct(shopId: shopId, productId: productId);
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    } finally {
      final nextBusy = {...state.busyProductIds}..remove(productId);
      emit(state.copyWith(busyProductIds: nextBusy));
    }
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
