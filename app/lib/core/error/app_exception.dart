/// One exception type for the whole app. The data layer translates whatever
/// the backend throws into this, so the domain and the UI never see a socket
/// error or a provider's own exception type.
class AppException implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  bool get isNetwork => code == 'network';
  bool get isAuth => code == 'auth';

  /// The token is gone or expired and the refresh did not bring it back. That is
  /// not a connection problem, and the screen must not say it is.
  bool get isSessionExpired => code == 'session_expired';

  @override
  String toString() => 'AppException($code): $message';
}
