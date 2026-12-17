import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../services/transactions_provider.dart';
import '../../helpers/db_helper.dart';
import '../../models/product_model.dart';
import '../../models/product_sell_unit_model.dart';
import '../../models/transaction_model.dart';
import '../../models/transaction_detail_model.dart';
import 'cashier_state.dart';

class CashierCubit extends Cubit<CashierState> {
  CashierCubit() : super(CashierState(cartItems: const []));

  bool _sameLine(TransactionDetailModel item, int productId, int? sellUnitId) {
    if (item.productId != productId) return false;
    if (sellUnitId == null && item.sellUnitId == null) return true;
    return item.sellUnitId == sellUnitId;
  }

  void addToCart(ProductModel product, {ProductSellUnitModel? sellUnit}) {
    final unit = sellUnit ?? product.defaultSellUnit;
    final available = unit.availableQty(product.stock);
    if (available <= 0) return;

    final existingIndex = state.cartItems.indexWhere(
      (item) => _sameLine(item, product.id!, unit.id),
    );

    List<TransactionDetailModel> updatedCart = List.from(state.cartItems);

    if (existingIndex >= 0) {
      final existingItem = state.cartItems[existingIndex];
      final newQty = existingItem.qty + 1;
      if (newQty > available) return;
      updatedCart[existingIndex] = existingItem.copyWith(
        qty: newQty,
        total: existingItem.price * newQty,
      );
    } else {
      updatedCart.add(TransactionDetailModel(
        productId: product.id!,
        sellUnitId: unit.id,
        sellUnitName: unit.name,
        conversionToBase: unit.conversionToBase,
        productName: product.name,
        hpp: unit.hpp,
        price: unit.price,
        qty: 1,
        total: unit.price,
      ));
    }

    emit(state.copyWith(
      cartItems: updatedCart,
      status: CashierStatus.initial,
    ));
  }

  void updateQuantity(int productId, int change, int maxStock, {int? sellUnitId}) {
    final index = state.cartItems.indexWhere(
      (item) => _sameLine(item, productId, sellUnitId),
    );
    if (index < 0) return;

    List<TransactionDetailModel> updatedCart = List.from(state.cartItems);
    final currentItem = state.cartItems[index];
    final newQty = currentItem.qty + change;

    if (newQty <= 0) {
      updatedCart.removeAt(index);
    } else {
      if (maxStock > 0 && newQty > maxStock) return;
      updatedCart[index] = currentItem.copyWith(
        qty: newQty,
        total: currentItem.price * newQty,
      );
    }

    emit(state.copyWith(
      cartItems: updatedCart,
      status: CashierStatus.initial,
    ));
  }

  void removeFromCart(int productId, {int? sellUnitId}) {
    List<TransactionDetailModel> updatedCart = List.from(state.cartItems);
    updatedCart.removeWhere((item) => _sameLine(item, productId, sellUnitId));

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

  void restoreCartFromDetails(List<TransactionDetailModel> details, double discountAmount, {int? pendingId}) {
    emit(CashierState(
      cartItems: details,
      discount: discountAmount,
      paidAmount: 0.0,
      status: CashierStatus.initial,
      pendingTransactionId: pendingId,
    ));
  }

  Future<void> checkout(
    String paymentMethod, {
    double taxRate = 0.0,
    bool isTaxEnabled = false,
    double rounding = 0.0,
  }) async {
    if (state.cartItems.isEmpty) return;

    emit(state.copyWith(status: CashierStatus.loading));

    try {
      final now = DateTime.now();

      final double netAmount = state.subtotal - state.discount;
      final double taxAmount = isTaxEnabled ? (netAmount * (taxRate / 100)) : 0.0;
      final double unroundedTotal = (netAmount + taxAmount) < 0 ? 0.0 : (netAmount + taxAmount);
      final double finalTotal = (unroundedTotal + rounding) < 0 ? 0.0 : (unroundedTotal + rounding);
      final double finalChangeAmount = state.paidAmount - finalTotal < 0 ? 0.0 : state.paidAmount - finalTotal;

      if (state.pendingTransactionId != null) {
        final pendingId = state.pendingTransactionId!;

        final success = await TransactionsProvider.updateStatus(
          id: pendingId,
          status: 2,
          subtotal: state.subtotal,
          discount: state.discount,
          tax: taxAmount,
          rounding: rounding,
          total: finalTotal,
          paidAmount: state.paidAmount,
          changeAmount: finalChangeAmount,
          paymentMethod: paymentMethod,
          paymentTime: now,
          details: state.cartItems,
        );

        if (!success) {
          throw Exception("Gagal melunasi transaksi pending di server.");
        }

        try {
          await DbHelper.instance.updateTransactionStatus(
            pendingId,
            2,
            paidAmount: state.paidAmount,
            changeAmount: finalChangeAmount,
            paymentMethod: paymentMethod,
            paymentTime: now,
          );
        } catch (e) {
          print('SQLite update backup error: $e');
        }

        emit(state.copyWith(status: CashierStatus.success, resetPendingId: true));
      } else {
        final dateStr = DateFormat('yyyyMMdd').format(now);
        final invoiceNo = 'TRX-$dateStr-001';

        final transaction = TransactionModel(
          invoiceNo: invoiceNo,
          subtotal: state.subtotal,
          discount: state.discount,
          tax: taxAmount,
          rounding: rounding,
          total: finalTotal,
          paidAmount: state.paidAmount,
          changeAmount: finalChangeAmount,
          paymentMethod: paymentMethod,
          status: 2,
          createdAt: now,
          paymentTime: now,
        );

        final successId = await TransactionsProvider.create(transaction, state.cartItems);
        if (successId == null) {
          throw Exception("Gagal menyimpan transaksi di server.");
        }

        try {
          final txToSave = TransactionModel(
            id: successId,
            invoiceNo: invoiceNo,
            subtotal: state.subtotal,
            discount: state.discount,
            tax: taxAmount,
            rounding: rounding,
            total: finalTotal,
            paidAmount: state.paidAmount,
            changeAmount: finalChangeAmount,
            paymentMethod: paymentMethod,
            status: 2,
            createdAt: now,
            paymentTime: now,
          );

          await DbHelper.instance.saveTransaction(txToSave, state.cartItems);
        } catch (e) {
          print('SQLite local backup error: $e');
        }

        emit(state.copyWith(status: CashierStatus.success));
      }
    } catch (e) {
      emit(state.copyWith(
        status: CashierStatus.error,
        errorMessage: 'Terjadi kesalahan saat transaksi: ${e.toString()}',
      ));
    }
  }

  Future<bool> holdCart({
    String? customerName,
    double taxRate = 0.0,
    bool isTaxEnabled = false,
    double rounding = 0.0,
  }) async {
    if (state.cartItems.isEmpty) return false;

    emit(state.copyWith(status: CashierStatus.loading));

    try {
      final now = DateTime.now();
      final dateStr = DateFormat('yyyyMMdd').format(now);
      final invoiceNo = 'TRX-$dateStr-001';

      final double netAmount = state.subtotal - state.discount;
      final double taxAmount = isTaxEnabled ? (netAmount * (taxRate / 100)) : 0.0;
      final double unroundedTotal = (netAmount + taxAmount) < 0 ? 0.0 : (netAmount + taxAmount);
      final double finalTotal = (unroundedTotal + rounding) < 0 ? 0.0 : (unroundedTotal + rounding);

      final transaction = TransactionModel(
        invoiceNo: invoiceNo,
        subtotal: state.subtotal,
        discount: state.discount,
        tax: taxAmount,
        rounding: rounding,
        total: finalTotal,
        paidAmount: 0.0,
        changeAmount: 0.0,
        paymentMethod: 'Pending',
        status: 1,
        customerName: customerName,
        createdAt: now,
        paymentTime: null,
      );

      final successId = await TransactionsProvider.create(transaction, state.cartItems);
      if (successId == null) {
        throw Exception("Gagal menyimpan ke server API.");
      }

      try {
        final txToSave = TransactionModel(
          id: successId,
          invoiceNo: invoiceNo,
          subtotal: state.subtotal,
          discount: state.discount,
          tax: taxAmount,
          rounding: rounding,
          total: finalTotal,
          paidAmount: 0.0,
          changeAmount: 0.0,
          paymentMethod: 'Pending',
          status: 1,
          customerName: customerName,
          createdAt: now,
          paymentTime: null,
        );

        await DbHelper.instance.saveTransaction(txToSave, state.cartItems);
      } catch (e) {
        print('SQLite local backup error: $e');
      }

      clearCart();
      return true;
    } catch (e) {
      emit(state.copyWith(
        status: CashierStatus.error,
        errorMessage: 'Gagal menyimpan transaksi pending: ${e.toString()}',
      ));
      return false;
    }
  }

  Future<bool> payPendingTransaction({
    required int pendingId,
    required double paidAmount,
    required double changeAmount,
    required String paymentMethod,
  }) async {
    try {
      final now = DateTime.now();

      await TransactionsProvider.updateStatus(
        id: pendingId,
        status: 2,
        paidAmount: paidAmount,
        changeAmount: changeAmount,
        paymentMethod: paymentMethod,
        paymentTime: now,
      );

      await DbHelper.instance.updateTransactionStatus(
        pendingId,
        2,
        paidAmount: paidAmount,
        changeAmount: changeAmount,
        paymentMethod: paymentMethod,
        paymentTime: now,
      );

      return true;
    } catch (e) {
      return false;
    }
  }
}
