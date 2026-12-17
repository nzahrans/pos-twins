class ProductSellUnitModel {
  final int? id;
  final int? productId;
  final String name;
  final String? barcode;
  final double conversionToBase;
  final double price;
  final double hpp;
  final bool isDefault;
  final int sortOrder;

  ProductSellUnitModel({
    this.id,
    this.productId,
    required this.name,
    this.barcode,
    this.conversionToBase = 1,
    required this.price,
    required this.hpp,
    this.isDefault = false,
    this.sortOrder = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      'name': name,
      'barcode': barcode,
      'conversion_to_base': conversionToBase,
      'price': price,
      'hpp': hpp,
      'is_default': isDefault,
      'sort_order': sortOrder,
    };
  }

  factory ProductSellUnitModel.fromMap(Map<String, dynamic> map) {
    return ProductSellUnitModel(
      id: map['id'] is int
          ? map['id'] as int
          : map['id'] == null
              ? null
              : int.tryParse(map['id'].toString()),
      productId: map['product_id'] is int
          ? map['product_id'] as int
          : map['product_id'] == null
              ? null
              : int.tryParse(map['product_id'].toString()),
      name: map['name'] as String? ?? 'pcs',
      barcode: map['barcode'] as String?,
      conversionToBase: map['conversion_to_base'] is num
          ? (map['conversion_to_base'] as num).toDouble()
          : double.tryParse('${map['conversion_to_base']}') ?? 1.0,
      price: map['price'] is num
          ? (map['price'] as num).toDouble()
          : double.tryParse('${map['price']}') ?? 0.0,
      hpp: map['hpp'] is num
          ? (map['hpp'] as num).toDouble()
          : double.tryParse('${map['hpp']}') ?? 0.0,
      isDefault: map['is_default'] == true ||
          map['is_default'] == 1 ||
          map['is_default'] == '1',
      sortOrder: map['sort_order'] is int
          ? map['sort_order'] as int
          : int.tryParse('${map['sort_order']}') ?? 0,
    );
  }

  ProductSellUnitModel copyWith({
    int? id,
    int? productId,
    String? name,
    String? barcode,
    double? conversionToBase,
    double? price,
    double? hpp,
    bool? isDefault,
    int? sortOrder,
    bool clearBarcode = false,
  }) {
    return ProductSellUnitModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      barcode: clearBarcode ? null : (barcode ?? this.barcode),
      conversionToBase: conversionToBase ?? this.conversionToBase,
      price: price ?? this.price,
      hpp: hpp ?? this.hpp,
      isDefault: isDefault ?? this.isDefault,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  int availableQty(int baseStock) {
    final conv = conversionToBase <= 0 ? 1.0 : conversionToBase;
    return (baseStock / conv).floor();
  }
}
