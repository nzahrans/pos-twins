class ProductModel {
  final int? id;
  final String? sku;
  final String name;
  final double hpp;
  final double price;
  final int stock;
  final int? categoryId;
  final String? imagePath;

  ProductModel({
    this.id,
    this.sku,
    required this.name,
    required this.hpp,
    required this.price,
    required this.stock,
    this.categoryId,
    this.imagePath,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'sku': sku,
      'name': name,
      'hpp': hpp,
      'price': price,
      'stock': stock,
      'category_id': categoryId,
      'image_path': imagePath,
    };
  }

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id'] as int?,
      sku: map['sku'] as String?,
      name: map['name'] as String,
      hpp: (map['hpp'] as num).toDouble(),
      price: (map['price'] as num).toDouble(),
      stock: map['stock'] as int,
      categoryId: map['category_id'] as int?,
      imagePath: map['image_path'] as String?,
    );
  }

  ProductModel copyWith({
    int? id,
    String? sku,
    String? name,
    double? hpp,
    double? price,
    int? stock,
    int? categoryId,
    String? imagePath,
  }) {
    return ProductModel(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      hpp: hpp ?? this.hpp,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      categoryId: categoryId ?? this.categoryId,
      imagePath: imagePath ?? this.imagePath,
    );
  }
}
