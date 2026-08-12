import 'package:dio/dio.dart';
import 'config.dart';

class SettingsProvider {
  static Future<Map<String, dynamic>?> getSettings() async {
    String url = "settings/Get.php";
    try {
      Response response = await getDio().get(url);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['success'] == 1 && data['settings'] != null) {
          return Map<String, dynamic>.from(data['settings']);
        }
      }
      return null;
    } catch (e) {
      print("[SettingsProvider] Error fetching settings: $e");
      return null;
    }
  }

  static Future<bool> updateSettings(Map<String, dynamic> settings) async {
    String url = "settings/Update.php";
    try {
      Response response = await getDio().post(url, data: settings);
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        return data['success'] == 1;
      }
      return false;
    } catch (e) {
      print("[SettingsProvider] Error updating settings: $e");
      return false;
    }
  }
}
