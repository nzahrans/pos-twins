class Env {
  // Default: HP via USB + adb reverse (jalankan: adb reverse tcp:8080 tcp:80)
  // Override: flutter run --dart-define=API_URL=http://IP_LAPTOP/pos_twins_api/

  static const String _apiUrlOverride =
      String.fromEnvironment('API_URL', defaultValue: '');

  static String get baseUrl {
    if (_apiUrlOverride.isNotEmpty) {
      final url = _apiUrlOverride.trim();
      return url.endsWith('/') ? url : '$url/';
    }
    return 'http://localhost:8080/pos_twins_api/';
  }

  static String get baseUrlImage => baseUrl;
}
