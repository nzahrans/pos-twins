import 'package:flutter_bloc/flutter_bloc.dart';
import '../../services/reports_provider.dart';
import '../../services/transactions_provider.dart';
import '../../models/transaction_model.dart';
import 'report_state.dart';

class ReportCubit extends Cubit<ReportState> {
  ReportCubit() : super(ReportInitial());

  Future<void> loadReports({DateTime? start, DateTime? end}) async {
    emit(ReportLoading());

    final now = DateTime.now();
    final startDate = start ?? DateTime(now.year, now.month, now.day, 0, 0, 0);
    final endDate = end ?? DateTime(now.year, now.month, now.day, 23, 59, 59);

    try {
      final data = await ReportsProvider.getSummary(startDate, endDate);

      if (data != null) {
        final summary = data['summary'] as Map<String, dynamic>;
        final bestSellers = List<Map<String, dynamic>>.from(data['best_sellers'] ?? []);
        final opex = data['operational_costs'] as Map<String, dynamic>? ?? {};

        final transactionsList = (data['transactions'] as List? ?? [])
            .map((json) => TransactionModel.fromMap(Map<String, dynamic>.from(json as Map)))
            .toList();

        emit(ReportLoaded(
          startDate: startDate,
          endDate: endDate,
          totalRevenue: (summary['revenue'] as num?)?.toDouble() ?? 0,
          totalCost: (summary['cost'] as num?)?.toDouble() ?? 0,
          totalProfit: (summary['gross_profit'] as num?)?.toDouble() ??
              (summary['profit'] as num?)?.toDouble() ??
              0,
          totalDiscount: (summary['discount'] as num?)?.toDouble() ?? 0,
          trxCount: (summary['trx_count'] as num?)?.toInt() ?? 0,
          operationalCost: (summary['operational_cost'] as num?)?.toDouble() ?? 0,
          operationalCostFixed:
              (summary['operational_cost_fixed'] as num?)?.toDouble() ?? 0,
          operationalCostVariable:
              (summary['operational_cost_variable'] as num?)?.toDouble() ?? 0,
          netProfitAfterOpex:
              (summary['net_profit_after_opex'] as num?)?.toDouble() ?? 0,
          paymentMethods:
              List<Map<String, dynamic>>.from(data['payment_methods'] ?? []),
          discountReport: Map<String, dynamic>.from(
            data['discount_report'] as Map? ?? {},
          ),
          byCategory: List<Map<String, dynamic>>.from(data['by_category'] ?? []),
          byProduct: List<Map<String, dynamic>>.from(data['by_product'] ?? []),
          bestSellers: bestSellers,
          opexFixedItems: List<Map<String, dynamic>>.from(opex['fixed'] ?? []),
          opexVariableItems:
              List<Map<String, dynamic>>.from(opex['variable'] ?? []),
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
