import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/database/db_helper.dart';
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
      // 1. Finance summary
      final summary = await DbHelper.instance.getFinanceSummary(startDate, endDate);
      final revenue = summary['revenue'] ?? 0.0;
      final cost = summary['cost'] ?? 0.0;
      final profit = summary['profit'] ?? 0.0;
      final discount = summary['discount'] ?? 0.0;

      // 2. Best selling products
      final bestSellers = await DbHelper.instance.getBestSellingProducts(startDate, endDate);

      // 3. Transactions list
      final transactions = await DbHelper.instance.getTransactions(
        startDate: startDate,
        endDate: endDate,
      );

      emit(ReportLoaded(
        startDate: startDate,
        endDate: endDate,
        totalRevenue: revenue,
        totalCost: cost,
        totalProfit: profit,
        totalDiscount: discount,
        bestSellers: bestSellers,
        transactions: transactions,
      ));
    } catch (e) {
      emit(ReportError('Gagal memuat laporan: ${e.toString()}'));
    }
  }

  Future<void> deleteInvoice(int id, DateTime start, DateTime end) async {
    try {
      await DbHelper.instance.deleteTransaction(id);
      await loadReports(start: start, end: end);
    } catch (e) {
      emit(ReportError('Gagal menghapus transaksi: ${e.toString()}'));
    }
  }
}
