class ProductModel {
  final int? id;
  final String? sku;
  final String name;
  final double hpp;
  final double price;
  final int stock;
  final int? categoryId;
  final String? imagePath;
  final String unit;

  ProductModel({
    this.id,
    this.sku,
    required this.name,
    required this.hpp,
    required this.price,
    required this.stock,
    this.categoryId,
    this.imagePath,
    this.unit = 'pcs',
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
      'unit': unit,
    };
  }

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id'] is int
          ? map['id'] as int
          : map['id'] == null
              ? null
              : int.tryParse(map['id'].toString()),
      sku: map['sku'] as String?,
      name: map['name'] as String,
      hpp: map['hpp'] is num
          ? (map['hpp'] as num).toDouble()
          : map['hpp'] == null
              ? 0.0
              : double.tryParse(map['hpp'].toString()) ?? 0.0,
      price: map['price'] is num
          ? (map['price'] as num).toDouble()
          : map['price'] == null
              ? 0.0
              : double.tryParse(map['price'].toString()) ?? 0.0,
      stock: map['stock'] is int
          ? map['stock'] as int
          : map['stock'] == null
              ? 0
              : int.tryParse(map['stock'].toString()) ?? 0,
      categoryId: map['category_id'] is int
          ? map['category_id'] as int
          : map['category_id'] == null
              ? null
              : int.tryParse(map['category_id'].toString()),
      imagePath: map['image_path'] as String?,
      unit: map['unit'] as String? ?? 'pcs',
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
    String? unit,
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
      unit: unit ?? this.unit,
    );
  }
}
