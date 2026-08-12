class TransactionDetailModel {
  final int? id;
  final int? transactionId;
  final int productId;
  final String productName;
  final double hpp;
  final double price;
  final int qty;
  final double total;

  TransactionDetailModel({
    this.id,
    this.transactionId,
    required this.productId,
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
}
