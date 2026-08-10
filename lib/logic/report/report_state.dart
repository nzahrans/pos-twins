import '../../data/models/transaction_model.dart';

abstract class ReportState {}

class ReportInitial extends ReportState {}

class ReportLoading extends ReportState {}

class ReportLoaded extends ReportState {
  final DateTime startDate;
  final DateTime endDate;
  final double totalRevenue;
  final double totalCost;
  final double totalProfit;
  final double totalDiscount;
  final List<Map<String, dynamic>> bestSellers;
  final List<TransactionModel> transactions;

  ReportLoaded({
    required this.startDate,
    required this.endDate,
    required this.totalRevenue,
    required this.totalCost,
    required this.totalProfit,
    required this.totalDiscount,
    required this.bestSellers,
    required this.transactions,
  });
}

class ReportError extends ReportState {
  final String message;
  ReportError(this.message);
}
