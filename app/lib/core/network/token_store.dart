/// Where the access and refresh tokens live between launches.
///
/// The interface is plain Dart so the client, the tests and the app can all use
/// it; the Flutter implementation keeps them in the platform keystore.
abstract class TokenStore {
  Future<String?> readAccessToken();
  Future<String?> readRefreshToken();
  Future<void> save(
      {required String accessToken, required String refreshToken});
  Future<void> clear();
}

/// Used by tests and by the demo build: nothing survives a restart.
class InMemoryTokenStore implements TokenStore {
  String? _access;
  String? _refresh;

  @override
  Future<String?> readAccessToken() async => _access;

  @override
  Future<String?> readRefreshToken() async => _refresh;

  @override
  Future<void> save(
      {required String accessToken, required String refreshToken}) async {
    _access = accessToken;
    _refresh = refreshToken;
  }

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }
}
