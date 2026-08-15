import '../../models/transaction_model.dart';
import '../../models/transaction_detail_model.dart';

class PendingState {
  final List<TransactionModel> pendingTransactions;
  final Map<int, List<TransactionDetailModel>> detailsMap;
  final bool isLoading;
  final String? errorMessage;

  PendingState({
    this.pendingTransactions = const [],
    this.detailsMap = const {},
    this.isLoading = false,
    this.errorMessage,
  });

  int get count => pendingTransactions.length;

  PendingState copyWith({
    List<TransactionModel>? pendingTransactions,
    Map<int, List<TransactionDetailModel>>? detailsMap,
    bool? isLoading,
    String? errorMessage,
  }) {
    return PendingState(
      pendingTransactions: pendingTransactions ?? this.pendingTransactions,
      detailsMap: detailsMap ?? this.detailsMap,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
