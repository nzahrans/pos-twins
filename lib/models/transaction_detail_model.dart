class TransactionDetailModel {
  final int? id;
  final int? transactionId;
  final int productId;
  final int? sellUnitId;
  final String? sellUnitName;
  final double conversionToBase;
  final String productName;
  final double hpp;
  final double price;
  final int qty;
  final double total;

  TransactionDetailModel({
    this.id,
    this.transactionId,
    required this.productId,
    this.sellUnitId,
    this.sellUnitName,
    this.conversionToBase = 1,
    required this.productName,
    required this.hpp,
    required this.price,
    required this.qty,
    required this.total,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (transactionId != null) 'transaction_id': transactionId,
      'product_id': productId,
      'sell_unit_id': sellUnitId,
      'sell_unit_name': sellUnitName,
      'conversion_to_base': conversionToBase,
      'product_name': productName,
      'hpp': hpp,
      'price': price,
      'qty': qty,
      'total': total,
    };
  }

  factory TransactionDetailModel.fromMap(Map<String, dynamic> map) {
    return TransactionDetailModel(
      id: map['id'] is int
          ? map['id'] as int
          : map['id'] == null
              ? null
              : int.tryParse(map['id'].toString()),
      transactionId: map['transaction_id'] is int
          ? map['transaction_id'] as int
          : map['transaction_id'] == null
              ? null
              : int.tryParse(map['transaction_id'].toString()),
      productId: map['product_id'] is int
          ? map['product_id'] as int
          : map['product_id'] == null
              ? 0
              : int.tryParse(map['product_id'].toString()) ?? 0,
      sellUnitId: map['sell_unit_id'] is int
          ? map['sell_unit_id'] as int
          : map['sell_unit_id'] == null
              ? null
              : int.tryParse(map['sell_unit_id'].toString()),
      sellUnitName: map['sell_unit_name'] as String?,
      conversionToBase: map['conversion_to_base'] is num
          ? (map['conversion_to_base'] as num).toDouble()
          : double.tryParse('${map['conversion_to_base']}') ?? 1.0,
      productName: map['product_name'] as String,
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
      qty: map['qty'] is int
          ? map['qty'] as int
          : map['qty'] == null
              ? 0
              : int.tryParse(map['qty'].toString()) ?? 0,
      total: map['total'] is num
          ? (map['total'] as num).toDouble()
          : map['total'] == null
              ? 0.0
              : double.tryParse(map['total'].toString()) ?? 0.0,
    );
  }

  TransactionDetailModel copyWith({
    int? id,
    int? transactionId,
    int? productId,
    int? sellUnitId,
    String? sellUnitName,
    double? conversionToBase,
    String? productName,
    double? hpp,
    double? price,
    int? qty,
    double? total,
  }) {
    return TransactionDetailModel(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      productId: productId ?? this.productId,
      sellUnitId: sellUnitId ?? this.sellUnitId,
      sellUnitName: sellUnitName ?? this.sellUnitName,
      conversionToBase: conversionToBase ?? this.conversionToBase,
      productName: productName ?? this.productName,
      hpp: hpp ?? this.hpp,
      price: price ?? this.price,
      qty: qty ?? this.qty,
      total: total ?? this.total,
    );
  }
}
