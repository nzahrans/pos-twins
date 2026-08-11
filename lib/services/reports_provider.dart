import 'package:dio/dio.dart';
import '../../data/models/transaction_detail_model.dart';
import 'config.dart';

class ReportsProvider {
  static Future<Map<String, dynamic>?> getSummary(DateTime startDate, DateTime endDate) async {
    final startStr = startDate.toIso8601String();
    final endStr = endDate.toIso8601String();
    String url = "reports/GetSummary.php?start_date=$startStr&end_date=$endStr";
    try {
      Response response = await getDio().get(url);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['success'] == 1) {
          return data as Map<String, dynamic>;
        }
      }
      return null;
    } catch (e) {
      print(e);
      return null;
    }
  }

  static Future<List<TransactionDetailModel>?> getTransactionDetails(int transactionId) async {
    String url = "transactions/GetDetails.php?transaction_id=$transactionId";
    try {
      Response response = await getDio().get(url);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['success'] == 1 && data['details'] != null) {
          final list = data['details'] as List;
          return list.map((json) => TransactionDetailModel.fromMap(json)).toList();
        }
      }
      return null;
    } catch (e) {
      print(e);
      return null;
    }
  }
}
