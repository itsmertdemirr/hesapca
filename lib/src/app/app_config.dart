class AppConfig {
  const AppConfig._();

  static const appName = 'Hesapça';
  static const tagline = 'Ön muhasebe, cebinde.';
  static const packageName = 'com.itsmertdemirr.hesapca';

  /// Demo verileri yalnızca açıkça istendiğinde oluşturulur:
  /// flutter run --dart-define=HESAPCA_DEMO=true
  static const demoMode = bool.fromEnvironment(
    'HESAPCA_DEMO',
    defaultValue: false,
  );
}
