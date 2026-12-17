class Env {
  static const String env = String.fromEnvironment('ENV', defaultValue: 'DEV');

  // --- PILIHAN BASE URL ---
  // 1. Chrome / macOS desktop: http://localhost/pos_twins_api/
  //    HP fisik via USB (adb reverse tcp:8080 tcp:80):
  static String get baseUrl => "http://localhost:8080/pos_twins_api/";

  // 2. HP fisik via Wi-Fi (ganti ke IP laptop):
  // static String get baseUrl => "http://192.168.18.219/pos_twins_api/";

  // 3. Android Emulator:
  // static String get baseUrl => "http://10.0.2.2/pos_twins_api/";

  static String get baseUrlImage => baseUrl;
}
