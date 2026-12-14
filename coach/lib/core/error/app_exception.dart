/// One exception type for the whole app. The data layer translates whatever
/// the backend throws into this, so the domain and the UI never see a
/// Supabase or socket error.
class AppException implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  bool get isNetwork => code == 'network';
  bool get isAuth => code == 'auth';

  @override
  String toString() => 'AppException($code): $message';
}
