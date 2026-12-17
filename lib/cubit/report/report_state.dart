import '../../models/transaction_model.dart';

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
  final int trxCount;
  final double operationalCost;
  final double operationalCostFixed;
  final double operationalCostVariable;
  final double netProfitAfterOpex;
  final List<Map<String, dynamic>> paymentMethods;
  final Map<String, dynamic> discountReport;
  final List<Map<String, dynamic>> byCategory;
  final List<Map<String, dynamic>> byProduct;
  final List<Map<String, dynamic>> bestSellers;
  final List<Map<String, dynamic>> opexFixedItems;
  final List<Map<String, dynamic>> opexVariableItems;
  final List<TransactionModel> transactions;

  ReportLoaded({
    required this.startDate,
    required this.endDate,
    required this.totalRevenue,
    required this.totalCost,
    required this.totalProfit,
    required this.totalDiscount,
    required this.trxCount,
    required this.operationalCost,
    required this.operationalCostFixed,
    required this.operationalCostVariable,
    required this.netProfitAfterOpex,
    required this.paymentMethods,
    required this.discountReport,
    required this.byCategory,
    required this.byProduct,
    required this.bestSellers,
    required this.opexFixedItems,
    required this.opexVariableItems,
    required this.transactions,
  });
}

class ReportError extends ReportState {
  final String message;
  ReportError(this.message);
}
