import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../services/transactions_provider.dart';
import '../../data/models/product_model.dart';
import '../../data/models/transaction_model.dart';
import '../../data/models/transaction_detail_model.dart';
import 'cashier_state.dart';

class CashierCubit extends Cubit<CashierState> {
  CashierCubit() : super(CashierState(cartItems: const []));

  void addToCart(ProductModel product) {
    final existingIndex = state.cartItems.indexWhere((item) => item.productId == product.id);

    List<TransactionDetailModel> updatedCart = List.from(state.cartItems);

    if (existingIndex >= 0) {
      final existingItem = state.cartItems[existingIndex];
      // Check stock limit
      if (existingItem.qty < product.stock) {
        updatedCart[existingIndex] = TransactionDetailModel(
          productId: existingItem.productId,
          productName: existingItem.productName,
          hpp: existingItem.hpp,
          price: existingItem.price,
          qty: existingItem.qty + 1,
          total: existingItem.price * (existingItem.qty + 1),
        );
      }
    } else {
      // Check if stock is available
      if (product.stock > 0) {
        updatedCart.add(TransactionDetailModel(
          productId: product.id!,
          productName: product.name,
          hpp: product.hpp,
          price: product.price,
          qty: 1,
          total: product.price,
        ));
      }
    }

    emit(state.copyWith(
      cartItems: updatedCart,
      status: CashierStatus.initial,
    ));
  }

  void updateQuantity(int productId, int change, int maxStock) {
    final index = state.cartItems.indexWhere((item) => item.productId == productId);
    if (index < 0) return;

    List<TransactionDetailModel> updatedCart = List.from(state.cartItems);
    final currentItem = state.cartItems[index];
    final newQty = currentItem.qty + change;

    if (newQty <= 0) {
      updatedCart.removeAt(index);
    } else if (newQty <= maxStock) {
      updatedCart[index] = TransactionDetailModel(
        productId: currentItem.productId,
        productName: currentItem.productName,
        hpp: currentItem.hpp,
        price: currentItem.price,
        qty: newQty,
        total: currentItem.price * newQty,
      );
    }

    emit(state.copyWith(
      cartItems: updatedCart,
      status: CashierStatus.initial,
    ));
  }

  void removeFromCart(int productId) {
    List<TransactionDetailModel> updatedCart = List.from(state.cartItems);
    updatedCart.removeWhere((item) => item.productId == productId);

    emit(state.copyWith(
      cartItems: updatedCart,
      status: CashierStatus.initial,
    ));
  }

  void applyDiscount(double amount) {
    emit(state.copyWith(
      discount: amount,
      status: CashierStatus.initial,
    ));
  }

  void setPaidAmount(double amount) {
    emit(state.copyWith(
      paidAmount: amount,
      status: CashierStatus.initial,
    ));
  }

  void clearCart() {
    emit(CashierState(
      cartItems: const [],
      discount: 0.0,
      paidAmount: 0.0,
      status: CashierStatus.initial,
    ));
  }

  Future<void> checkout(String paymentMethod) async {
    if (state.cartItems.isEmpty) return;

    emit(state.copyWith(status: CashierStatus.loading));

    try {
      final now = DateTime.now();
      final dateStr = DateFormat('yyyyMMdd').format(now);
      final timeStr = DateFormat('HHmmss').format(now);
      final invoiceNo = 'TRX-$dateStr-$timeStr';

      final transaction = TransactionModel(
        invoiceNo: invoiceNo,
        subtotal: state.subtotal,
        discount: state.discount,
        total: state.total,
        paidAmount: state.paidAmount,
        changeAmount: state.changeAmount,
        paymentMethod: paymentMethod,
        createdAt: now,
      );

      // Save to MySQL via API
      final successId = await TransactionsProvider.create(transaction, state.cartItems);
      if (successId == null) {
        throw Exception("Gagal menyimpan transaksi di server.");
      }

      emit(state.copyWith(status: CashierStatus.success));
    } catch (e) {
      emit(state.copyWith(
        status: CashierStatus.error,
        errorMessage: 'Terjadi kesalahan saat transaksi: ${e.toString()}',
      ));
    }
  }
}
