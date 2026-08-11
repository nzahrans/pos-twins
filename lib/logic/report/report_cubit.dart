import 'package:flutter_bloc/flutter_bloc.dart';
import '../../services/reports_provider.dart';
import '../../services/transactions_provider.dart';
import '../../data/models/transaction_model.dart';
import 'report_state.dart';

class ReportCubit extends Cubit<ReportState> {
  ReportCubit() : super(ReportInitial());

  Future<void> loadReports({DateTime? start, DateTime? end}) async {
    emit(ReportLoading());

    // Default to today
    final now = DateTime.now();
    final startDate = start ?? DateTime(now.year, now.month, now.day, 0, 0, 0);
    final endDate = end ?? DateTime(now.year, now.month, now.day, 23, 59, 59);

    try {
      final data = await ReportsProvider.getSummary(startDate, endDate);

      if (data != null) {
        final summary = data['summary'] as Map<String, dynamic>;
        final bestSellers = List<Map<String, dynamic>>.from(data['best_sellers'] ?? []);
        
        final transactionsList = (data['transactions'] as List)
            .map((json) => TransactionModel.fromMap(json))
            .toList();

        emit(ReportLoaded(
          startDate: startDate,
          endDate: endDate,
          totalRevenue: (summary['revenue'] as num).toDouble(),
          totalCost: (summary['cost'] as num).toDouble(),
          totalProfit: (summary['profit'] as num).toDouble(),
          totalDiscount: (summary['discount'] as num).toDouble(),
          bestSellers: bestSellers,
          transactions: transactionsList,
        ));
      } else {
        emit(ReportError('Gagal memuat data laporan dari server.'));
      }
    } catch (e) {
      emit(ReportError('Gagal memuat laporan: ${e.toString()}'));
    }
  }

  Future<void> deleteInvoice(int id, DateTime start, DateTime end) async {
    try {
      final success = await TransactionsProvider.delete(id);
      if (!success) {
        throw Exception("Gagal membatalkan transaksi di server.");
      }
      await loadReports(start: start, end: end);
    } catch (e) {
      emit(ReportError('Gagal menghapus transaksi: ${e.toString()}'));
    }
  }
}
