import 'package:dio/dio.dart';
import 'config.dart';

class DashboardProvider {
  static Future<Map<String, dynamic>?> getDashboardData() async {
    String url = "charts/GetDashboardData.php";
    try {
      Response response = await getDio().get(url);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['success'] == 1 && data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
      }
      return null;
    } catch (e) {
      print(e);
      return null;
    }
  }
}
