import 'package:equatable/equatable.dart';

enum ProductUnit {
  kg('kg'),
  gram('gram'),
  litre('litre'),
  ml('ml'),
  piece('piece');

  const ProductUnit(this.label);
  final String label;

  static ProductUnit fromLabel(String value) {
    return ProductUnit.values.firstWhere(
      (u) => u.label.toLowerCase() == value.toLowerCase(),
      orElse: () => ProductUnit.piece,
    );
  }
}

class Product extends Equatable {
  const Product({
    required this.id,
    required this.shopId,
    required this.name,
    required this.category,
    required this.sellingPricePaise,
    this.offerPricePaise,
    required this.unit,
    required this.quantity,
    required this.description,
    required this.isAvailable,
    this.imagePath,
    this.version = 1,
    required this.updatedAt,
  });

  final String id;
  final String shopId;
  final String name;
  final String category;
  final int sellingPricePaise;
  final int? offerPricePaise;
  final ProductUnit unit;
  final double quantity;
  final String description;
  final bool isAvailable;
  final String? imagePath;
  final int version;
  final DateTime updatedAt;

  /// Quantity zero means effectively out of stock even if manual toggle is true.
  bool get isEffectivelyAvailable => isAvailable && quantity > 0;

  Product copyWith({
    String? name,
    String? category,
    int? sellingPricePaise,
    int? offerPricePaise,
    bool clearOfferPrice = false,
    ProductUnit? unit,
    double? quantity,
    String? description,
    bool? isAvailable,
    String? imagePath,
    int? version,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id,
      shopId: shopId,
      name: name ?? this.name,
      category: category ?? this.category,
      sellingPricePaise: sellingPricePaise ?? this.sellingPricePaise,
      offerPricePaise:
          clearOfferPrice ? null : (offerPricePaise ?? this.offerPricePaise),
      unit: unit ?? this.unit,
      quantity: quantity ?? this.quantity,
      description: description ?? this.description,
      isAvailable: isAvailable ?? this.isAvailable,
      imagePath: imagePath ?? this.imagePath,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        shopId,
        name,
        category,
        sellingPricePaise,
        offerPricePaise,
        unit,
        quantity,
        description,
        isAvailable,
        imagePath,
        version,
        updatedAt,
      ];
}

class ProductMetrics extends Equatable {
  const ProductMetrics({
    required this.totalCount,
    required this.availableCount,
    required this.outOfStockCount,
  });

  final int totalCount;
  final int availableCount;
  final int outOfStockCount;

  @override
  List<Object?> get props => [totalCount, availableCount, outOfStockCount];
}

class CategoryItem extends Equatable {
  const CategoryItem({
    required this.id,
    required this.name,
    this.parentId,
    this.parentName,
  });

  final String id;
  final String name;
  final String? parentId;
  final String? parentName;

  @override
  List<Object?> get props => [id, name, parentId, parentName];
}

abstract interface class ProductRepository {
  Future<List<String>> getProductCategories({String? parentId});
  Future<List<Product>> getProducts({
    required String shopId,
    String? query,
    String? category,
    bool? availableOnly,
  });
  Stream<List<Product>> watchProducts(String shopId);
  Future<ProductMetrics> getMetrics(String shopId);
  Future<Product> createProduct(Product product);
  Future<Product> updateProduct(Product product);
  Future<void> deleteProduct({required String shopId, required String productId});
  Future<Product> toggleAvailability({
    required String shopId,
    required String productId,
    required bool isAvailable,
  });
}
