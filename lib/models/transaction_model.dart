class TransactionModel {
  final int? id;
  final String invoiceNo;
  final double subtotal;
  final double discount;
  final double tax;
  final double rounding;
  final double total;
  final double paidAmount;
  final double changeAmount;
  final String paymentMethod;
  final int status;
  final String? customerName;
  final DateTime createdAt;
  final DateTime? paymentTime;

  TransactionModel({
    this.id,
    required this.invoiceNo,
    required this.subtotal,
    required this.discount,
    this.tax = 0.0,
    this.rounding = 0.0,
    required this.total,
    required this.paidAmount,
    required this.changeAmount,
    required this.paymentMethod,
    this.status = 2,
    this.customerName,
    required this.createdAt,
    this.paymentTime,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'invoice_no': invoiceNo,
      'subtotal': subtotal,
      'discount': discount,
      'tax': tax,
      'rounding': rounding,
      'total': total,
      'paid_amount': paidAmount,
      'change_amount': changeAmount,
      'payment_method': paymentMethod,
      'status': status,
      if (customerName != null) 'customer_name': customerName,
      'created_at': createdAt.toIso8601String(),
      if (paymentTime != null) 'payment_time': paymentTime!.toIso8601String(),
    };
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] is int
          ? map['id'] as int
          : map['id'] == null
              ? null
              : int.tryParse(map['id'].toString()),
      invoiceNo: map['invoice_no'] as String,
      subtotal: map['subtotal'] is num
          ? (map['subtotal'] as num).toDouble()
          : map['subtotal'] == null
              ? 0.0
              : double.tryParse(map['subtotal'].toString()) ?? 0.0,
      discount: map['discount'] is num
          ? (map['discount'] as num).toDouble()
          : map['discount'] == null
              ? 0.0
              : double.tryParse(map['discount'].toString()) ?? 0.0,
      tax: map['tax'] is num
          ? (map['tax'] as num).toDouble()
          : map['tax'] == null
              ? 0.0
              : double.tryParse(map['tax'].toString()) ?? 0.0,
      rounding: map['rounding'] is num
          ? (map['rounding'] as num).toDouble()
          : map['rounding'] == null
              ? 0.0
              : double.tryParse(map['rounding'].toString()) ?? 0.0,
      total: map['total'] is num
          ? (map['total'] as num).toDouble()
          : map['total'] == null
              ? 0.0
              : double.tryParse(map['total'].toString()) ?? 0.0,
      paidAmount: map['paid_amount'] is num
          ? (map['paid_amount'] as num).toDouble()
          : map['paid_amount'] == null
              ? 0.0
              : double.tryParse(map['paid_amount'].toString()) ?? 0.0,
      changeAmount: map['change_amount'] is num
          ? (map['change_amount'] as num).toDouble()
          : map['change_amount'] == null
              ? 0.0
              : double.tryParse(map['change_amount'].toString()) ?? 0.0,
      paymentMethod: map['payment_method'] as String? ?? 'Cash',
      status: map['status'] is int
          ? map['status'] as int
          : map['status'] == null
              ? 2
              : int.tryParse(map['status'].toString()) ?? 2,
      customerName: map['customer_name'] as String?,
      createdAt: map['created_at'] != null ? DateTime.parse(map['created_at'] as String) : DateTime.now(),
      paymentTime: map['payment_time'] != null && map['payment_time'].toString().isNotEmpty
          ? DateTime.parse(map['payment_time'] as String)
          : null,
    );
  }
}
