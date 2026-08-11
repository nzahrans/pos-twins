import 'package:dio/dio.dart';
import '../../data/models/transaction_model.dart';
import '../../data/models/transaction_detail_model.dart';
import 'config.dart';

class TransactionsProvider {
  static Future<int?> create(
    TransactionModel transaction,
    List<TransactionDetailModel> details,
  ) async {
    String url = "transactions/Create.php";
    try {
      final txMap = transaction.toMap();
      txMap.remove('id'); // ID is auto-incremented by MySQL
      
      // Convert list of details to list of maps
      final detailsList = details.map((d) => d.toMap()).toList();
      
      final body = {
        ...txMap,
        "details": detailsList,
      };

      Response response = await getDio().post(url, data: body);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['success'] == 1 && data['id'] != null) {
          return int.tryParse(data['id'].toString());
        }
      }
      return null;
    } catch (e) {
      print(e);
      return null;
    }
  }

  static Future<bool> delete(int id) async {
    String url = "transactions/Delete.php";
    try {
      var body = {
        "id": id,
      };
      Response response = await getDio().post(url, data: body);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        return data['success'] == 1;
      }
      return false;
    } catch (e) {
      print(e);
      return false;
    }
  }
}
