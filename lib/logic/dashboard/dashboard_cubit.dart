import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/database/db_helper.dart';
import 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit() : super(DashboardInitial());

  Future<void> loadDashboard() async {
    emit(DashboardLoading());
    try {
      final now = DateTime.now();
      final startOfToday = DateTime(now.year, now.month, now.day, 0, 0, 0);
      final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);

      // 1. Finance summary for today
      final summary = await DbHelper.instance.getFinanceSummary(startOfToday, endOfToday);
      final revenue = summary['revenue'] ?? 0.0;
      final profit = summary['profit'] ?? 0.0;

      // 2. Transaction count for today
      final todayTrx = await DbHelper.instance.getTransactions(
        startDate: startOfToday,
        endDate: endOfToday,
      );
      final trxCount = todayTrx.length;

      // 3. Low stock products (stok <= 5)
      final allProducts = await DbHelper.instance.getAllProducts();
      final lowStock = allProducts.where((p) => p.stock <= 5).toList();

      // 4. Sales trend for the last 7 days
      final sevenDaysAgo = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
      final trend = await DbHelper.instance.getDailySalesTrend(
        DateTime(sevenDaysAgo.year, sevenDaysAgo.month, sevenDaysAgo.day, 0, 0, 0),
        DateTime(now.year, now.month, now.day, 23, 59, 59),
      );

      emit(DashboardLoaded(
        todayRevenue: revenue,
        todayProfit: profit,
        todayTrxCount: trxCount,
        lowStockProducts: lowStock,
        weeklySalesTrend: trend,
      ));
    } catch (e) {
      emit(DashboardError('Gagal memuat ringkasan dashboard: ${e.toString()}'));
    }
  }
}
