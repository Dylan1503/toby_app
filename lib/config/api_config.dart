class ApiConfig {
  static const baseUrl = 'https://web.fjkm-safif.mg/api/mobile';

  /// Injectée à la compilation, jamais écrite dans le code :
  /// `flutter run --dart-define=TOBY_API_KEY=...`
  static const apiKey = String.fromEnvironment('TOBY_API_KEY');
}
