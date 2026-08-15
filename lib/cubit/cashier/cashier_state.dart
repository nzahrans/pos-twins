import '../../models/transaction_detail_model.dart';

enum CashierStatus { initial, loading, success, error }

class CashierState {
  final List<TransactionDetailModel> cartItems;
  final double discount;
  final double paidAmount;
  final CashierStatus status;
  final int? pendingTransactionId;
  final String? errorMessage;

  CashierState({
    required this.cartItems,
    this.discount = 0.0,
    this.paidAmount = 0.0,
    this.status = CashierStatus.initial,
    this.pendingTransactionId,
    this.errorMessage,
  });

  double get subtotal {
    return cartItems.fold(0.0, (sum, item) => sum + item.total);
  }

  int get totalItems {
    return cartItems.fold(0, (sum, item) => sum + item.qty);
  }

  double get total {
    final net = subtotal - discount;
    return net < 0 ? 0.0 : net;
  }

  double get changeAmount {
    if (paidAmount < total) return 0.0;
    return paidAmount - total;
  }

  CashierState copyWith({
    List<TransactionDetailModel>? cartItems,
    double? discount,
    double? paidAmount,
    CashierStatus? status,
    int? pendingTransactionId,
    bool resetPendingId = false,
    String? errorMessage,
  }) {
    return CashierState(
      cartItems: cartItems ?? this.cartItems,
      discount: discount ?? this.discount,
      paidAmount: paidAmount ?? this.paidAmount,
      status: status ?? this.status,
      pendingTransactionId: resetPendingId ? null : (pendingTransactionId ?? this.pendingTransactionId),
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
