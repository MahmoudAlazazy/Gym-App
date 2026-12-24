import 'app_exception.dart';

/// Runs one repository call and makes sure only [AppException] leaves the data
/// layer.
///
/// Every repository wrapped its body in the same try/catch: rethrow an
/// [AppException], turn anything else into one. Fifteen copies of that meant
/// fifteen places to forget it, and one repository that threw a raw socket
/// error all the way to a screen. This is that wrapper, once.
Future<T> guardRepository<T>(Future<T> Function() body) async {
  try {
    return await body();
  } on AppException {
    rethrow;
  } catch (e) {
    throw AppException(e.toString(), code: 'unknown');
  }
}
