/// The app's own constants.
///
/// The backend address is not here: it lives in `ApiConfig`, which reads
/// `API_BASE_URL` at build time. What is left are the words the brand draws
/// itself with, which are the same in every build.
abstract final class AppConfig {
  static const String brandLineOne = 'FIT';
  static const String brandLineTwo = 'CLUB';

  /// The line under the wordmark. Arabic in the Arabic build; the wordmark
  /// itself stays Latin.
  static const String brandTagline = 'اتمرن مع مدرب حقيقي';
}
