import 'product_sell_unit_model.dart';

class ProductModel {
  final int? id;
  final String? sku;
  final String name;
  final double hpp;
  final double price;
  final int stock;
  final int alertStock;
  final int? categoryId;
  final String? imagePath;
  final String unit;
  final String baseUnit;
  final List<ProductSellUnitModel> sellUnits;

  ProductModel({
    this.id,
    this.sku,
    required this.name,
    required this.hpp,
    required this.price,
    required this.stock,
    this.alertStock = 5,
    this.categoryId,
    this.imagePath,
    this.unit = 'pcs',
    this.baseUnit = 'pcs',
    this.sellUnits = const [],
  });

  bool get isOutOfStock => stock <= 0;

  bool get isLowStock => stock > 0 && stock <= alertStock;

  ProductSellUnitModel get defaultSellUnit {
    if (sellUnits.isEmpty) {
      return ProductSellUnitModel(
        name: unit,
        barcode: sku,
        conversionToBase: 1,
        price: price,
        hpp: hpp,
        isDefault: true,
      );
    }
    return sellUnits.firstWhere(
      (u) => u.isDefault,
      orElse: () => sellUnits.first,
    );
  }

  Map<String, dynamic> toMap() {
    final def = defaultSellUnit;
    return {
      if (id != null) 'id': id,
      'sku': sku ?? def.barcode,
      'name': name,
      'hpp': def.hpp,
      'price': def.price,
      'stock': stock,
      'alert_stock': alertStock,
      'category_id': categoryId,
      'image_path': imagePath,
      'unit': def.name,
      'base_unit': baseUnit,
      'sell_units': sellUnits.map((u) => u.toMap()).toList(),
    };
  }

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    List<ProductSellUnitModel> units = [];
    if (map['sell_units'] is List) {
      units = (map['sell_units'] as List)
          .map((e) => ProductSellUnitModel.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    }

    final price = map['price'] is num
        ? (map['price'] as num).toDouble()
        : double.tryParse('${map['price']}') ?? 0.0;
    final hpp = map['hpp'] is num
        ? (map['hpp'] as num).toDouble()
        : double.tryParse('${map['hpp']}') ?? 0.0;
    final unit = map['unit'] as String? ?? 'pcs';
    final sku = map['sku'] as String?;

    if (units.isEmpty) {
      units = [
        ProductSellUnitModel(
          name: unit,
          barcode: sku,
          conversionToBase: 1,
          price: price,
          hpp: hpp,
          isDefault: true,
        ),
      ];
    }

    return ProductModel(
      id: map['id'] is int
          ? map['id'] as int
          : map['id'] == null
              ? null
              : int.tryParse(map['id'].toString()),
      sku: sku,
      name: map['name'] as String,
      hpp: hpp,
      price: price,
      stock: map['stock'] is int
          ? map['stock'] as int
          : map['stock'] == null
              ? 0
              : int.tryParse(map['stock'].toString()) ?? 0,
      alertStock: map['alert_stock'] is int
          ? map['alert_stock'] as int
          : map['alert_stock'] == null
              ? 5
              : int.tryParse(map['alert_stock'].toString()) ?? 5,
      categoryId: map['category_id'] is int
          ? map['category_id'] as int
          : map['category_id'] == null
              ? null
              : int.tryParse(map['category_id'].toString()),
      imagePath: map['image_path'] as String?,
      unit: unit,
      baseUnit: map['base_unit'] as String? ?? unit,
      sellUnits: units,
    );
  }

  ProductModel copyWith({
    int? id,
    String? sku,
    String? name,
    double? hpp,
    double? price,
    int? stock,
    int? alertStock,
    int? categoryId,
    bool clearCategoryId = false,
    String? imagePath,
    String? unit,
    String? baseUnit,
    List<ProductSellUnitModel>? sellUnits,
  }) {
    return ProductModel(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      hpp: hpp ?? this.hpp,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      alertStock: alertStock ?? this.alertStock,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      imagePath: imagePath ?? this.imagePath,
      unit: unit ?? this.unit,
      baseUnit: baseUnit ?? this.baseUnit,
      sellUnits: sellUnits ?? this.sellUnits,
    );
  }
}
