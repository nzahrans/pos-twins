class Env {
  static const String env = String.fromEnvironment('ENV', defaultValue: 'DEV');

  // Ganti URL ini dengan IP lokal komputer server Anda jika dijalankan dari HP fisik
  // Jika menggunakan Android Emulator, gunakan http://10.0.2.2/pos_twins_backend/
  static String get baseUrl => "http://localhost/pos_twins_backend/";

  static String get baseUrlImage => baseUrl;
}
