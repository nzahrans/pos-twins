class Env {
  static const String env = String.fromEnvironment('ENV', defaultValue: 'DEV');

  // --- PILIHAN BASE URL ---
  // 1. Gunakan ini jika terhubung ke HP Fisik via Kabel USB (ADB Reverse Port Forwarding):
  static String get baseUrl => "http://localhost/pos_twins_api/";

  // 2. Gunakan ini jika dijalankan dari HP Fisik via Wi-Fi (IP Laptop):
  // static String get baseUrl => "http://10.72.1.172/pos_twins_api/";

  // 3. Gunakan ini jika dijalankan dari Android Emulator:
  // static String get baseUrl => "http://10.0.2.2/pos_twins_api/";

  static String get baseUrlImage => baseUrl;
}
