/// Where the access and refresh tokens live between launches.
///
/// The interface is plain Dart so the client, the tests and the app can all use
/// it; the Flutter implementation keeps them in the platform keystore.
abstract class TokenStore {
  Future<String?> readAccessToken();
  Future<String?> readRefreshToken();
  Future<void> save({required String accessToken, required String refreshToken});
  Future<void> clear();
}

/// Used by tests and by the demo build: nothing survives a restart.
class InMemoryTokenStore implements TokenStore {  String? _access;
  String? _refresh;

  @override
  Future<String?> readAccessToken() async => _access;

  @override
  Future<String?> readRefreshToken() async => _refresh;

  @override
  Future<void> save({required String accessToken, required String refreshToken}) async {
    _access = accessToken;
    _refresh = refreshToken;
  }

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }
}

/// Wraps the real store and remembers, in memory, whether there is a session.
///
/// The application screen asks that question synchronously before it knows
/// which step to open, while the tokens themselves live in the keystore and can
/// only be read asynchronously. This keeps the answer in one place instead of
/// letting each caller cache its own copy: it is set when a token is read,
/// saved or cleared.
class SessionAwareTokenStore implements TokenStore {
  SessionAwareTokenStore(this._inner);

  final TokenStore _inner;
  bool _signedIn = false;

  /// True once a token has been read back or saved in this run.
  bool get hasSession => _signedIn;

  @override
  Future<String?> readAccessToken() async {
    final token = await _inner.readAccessToken();
    _signedIn = token != null && token.isNotEmpty;
    return token;
  }

  @override
  Future<String?> readRefreshToken() => _inner.readRefreshToken();

  @override
  Future<void> save({required String accessToken, required String refreshToken}) async {
    await _inner.save(accessToken: accessToken, refreshToken: refreshToken);
    _signedIn = accessToken.isNotEmpty;
  }

  @override
  Future<void> clear() async {
    await _inner.clear();
    _signedIn = false;
  }
}
