import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/transaction_model.dart';
import '../../models/transaction_detail_model.dart';
import '../../helpers/db_helper.dart';
import '../../services/transactions_provider.dart';
import 'pending_state.dart';

class PendingCubit extends Cubit<PendingState> {
  PendingCubit() : super(PendingState());

  Future<void> loadPendingTransactions() async {
    emit(state.copyWith(isLoading: true, errorMessage: null));

    try {
      // 1. Try API Backend first
      List<TransactionModel> pendingList = await TransactionsProvider.getPending();

      // Fallback to SQLite if API is empty
      if (pendingList.isEmpty) {
        try {
          pendingList = await DbHelper.instance.getPendingTransactions();
        } catch (_) {}
      }

      // 2. Fetch details for each pending transaction
      final Map<int, List<TransactionDetailModel>> detailsMap = {};
      for (final tx in pendingList) {
        if (tx.id != null) {
          List<TransactionDetailModel> details = await TransactionsProvider.getDetails(tx.id!);
          if (details.isEmpty) {
            try {
              details = await DbHelper.instance.getTransactionDetails(tx.id!);
            } catch (_) {}
          }
          detailsMap[tx.id!] = details;
        }
      }

      emit(state.copyWith(
        pendingTransactions: pendingList,
        detailsMap: detailsMap,
        isLoading: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal memuat transaksi pending: ${e.toString()}',
      ));
    }
  }

  Future<bool> cancelPendingTransaction(int id) async {
    try {
      // Update status in API and SQLite
      await TransactionsProvider.updateStatus(id: id, status: 3);
      await DbHelper.instance.updateTransactionStatus(id, 3);

      await loadPendingTransactions();
      return true;
    } catch (e) {
      return false;
    }
  }
}
