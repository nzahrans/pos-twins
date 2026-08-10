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
      id: map['id'] as int?,
      transactionId: map['transaction_id'] as int?,
      productId: map['product_id'] as int,
      productName: map['product_name'] as String,
      hpp: (map['hpp'] as num).toDouble(),
      price: (map['price'] as num).toDouble(),
      qty: map['qty'] as int,
      total: (map['total'] as num).toDouble(),
    );
  }
}
