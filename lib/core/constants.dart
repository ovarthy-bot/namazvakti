/// Application-wide constants.
abstract final class AppConstants {
  /// Default location: Çatalca, İstanbul.
  static const double defaultLatitude = 41.143;
  static const double defaultLongitude = 28.461;
  static const String defaultCityName = 'Çatalca, İstanbul';

  /// Aladhan calculation method 13 = Diyanet İşleri Başkanlığı.
  static const int calculationMethod = 13;

  static const Duration requestTimeout = Duration(seconds: 10);
}
