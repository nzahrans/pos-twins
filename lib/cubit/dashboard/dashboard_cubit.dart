import 'package:flutter_bloc/flutter_bloc.dart';
import '../../services/dashboard_provider.dart';
import '../../models/product_model.dart';
import 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit() : super(DashboardInitial());

  Future<void> loadDashboard() async {
    emit(DashboardLoading());
    try {
      final data = await DashboardProvider.getDashboardData();
      
      if (data != null) {
        final lowStock = (data['low_stock_products'] as List? ?? [])
            .map((json) => ProductModel.fromMap(Map<String, dynamic>.from(json as Map)))
            .toList();
        final outOfStock = (data['out_of_stock_products'] as List? ?? [])
            .map((json) => ProductModel.fromMap(Map<String, dynamic>.from(json as Map)))
            .toList();

        emit(DashboardLoaded(
          todayRevenue: (data['today_revenue'] as num).toDouble(),
          todayProfit: (data['today_profit'] as num).toDouble(),
          todayTrxCount: data['today_trx_count'] as int,
          lowStockProducts: lowStock,
          outOfStockProducts: outOfStock,
          weeklySalesTrend: List<Map<String, dynamic>>.from(data['weekly_sales_trend'] ?? []),
        ));
      } else {
        emit(DashboardError('Gagal memuat data dari server.'));
      }
    } catch (e) {
      emit(DashboardError('Gagal memuat ringkasan dashboard: ${e.toString()}'));
    }
  }
}
