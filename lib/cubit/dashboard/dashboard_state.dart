import '../../models/product_model.dart';

abstract class DashboardState {}

class DashboardInitial extends DashboardState {}

class DashboardLoading extends DashboardState {}

class DashboardLoaded extends DashboardState {
  final double todayRevenue;
  final double todayProfit;
  final int todayTrxCount;
  final List<ProductModel> lowStockProducts;
  final List<ProductModel> outOfStockProducts;
  final List<Map<String, dynamic>> weeklySalesTrend;

  DashboardLoaded({
    required this.todayRevenue,
    required this.todayProfit,
    required this.todayTrxCount,
    required this.lowStockProducts,
    required this.outOfStockProducts,
    required this.weeklySalesTrend,
  });
}

class DashboardError extends DashboardState {
  final String message;
  DashboardError(this.message);
}
