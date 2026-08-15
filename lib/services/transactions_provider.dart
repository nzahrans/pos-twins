import 'package:dio/dio.dart';
import '../models/transaction_model.dart';
import '../models/transaction_detail_model.dart';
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

  static Future<bool> updateStatus({
    required int id,
    required int status,
    double? subtotal,
    double? discount,
    double? tax,
    double? rounding,
    double? total,
    double? paidAmount,
    double? changeAmount,
    String? paymentMethod,
    DateTime? paymentTime,
    List<TransactionDetailModel>? details,
  }) async {
    String url = "transactions/UpdateStatus.php";
    try {
      final body = {
        "id": id,
        "status": status,
        if (subtotal != null) "subtotal": subtotal,
        if (discount != null) "discount": discount,
        if (tax != null) "tax": tax,
        if (rounding != null) "rounding": rounding,
        if (total != null) "total": total,
        if (paidAmount != null) "paid_amount": paidAmount,
        if (changeAmount != null) "change_amount": changeAmount,
        if (paymentMethod != null) "payment_method": paymentMethod,
        if (paymentTime != null) "payment_time": paymentTime.toIso8601String(),
        if (details != null) "details": details.map((d) => d.toMap()).toList(),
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

  static Future<List<TransactionModel>> getPending() async {
    String url = "transactions/GetAll.php?status=1";
    try {
      Response response = await getDio().get(url);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['success'] == 1 && data['transactions'] != null) {
          final List list = data['transactions'];
          return list.map((item) => TransactionModel.fromMap(item)).toList();
        }
      }
      return [];
    } catch (e) {
      print(e);
      return [];
    }
  }

  static Future<List<TransactionDetailModel>> getDetails(int transactionId) async {
    String url = "transactions/GetDetails.php?transaction_id=$transactionId";
    try {
      Response response = await getDio().get(url);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['success'] == 1 && data['details'] != null) {
          final List list = data['details'];
          return list.map((item) => TransactionDetailModel.fromMap(item)).toList();
        }
      }
      return [];
    } catch (e) {
      print(e);
      return [];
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
