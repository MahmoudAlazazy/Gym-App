import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'token_store.dart';

/// The real [TokenStore]: the access and refresh tokens live in the platform
/// keystore (Keychain on iOS, EncryptedSharedPreferences on Android), never in
/// plain preferences and never in memory longer than a call needs them.
class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            // Pinned explicitly: the defaults are the plugin's to change, and a
            // quiet change to the Android backend would make every stored token
            // unreadable, which looks to the person like being signed out.
            const FlutterSecureStorage(
              aOptions: AndroidOptions(resetOnError: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  final FlutterSecureStorage _storage;

  /// The pair as this process last wrote it.
  ///
  /// The keystore is the place it lives between launches, but a read straight
  /// after a write is not guaranteed to see it back: on the phone that made the
  /// sign-in look like it had left nobody signed in, and the gate sent the
  /// person who had just signed in back to the walkthrough. A write updates
  /// this cache first, so the rest of the same launch never depends on the
  /// keystore round-trip.
  static String? _cachedAccess;
  static String? _cachedRefresh;

  static const _accessKey = 'fitclub.access_token';
  static const _refreshKey = 'fitclub.refresh_token';

  @override
  Future<String?> readAccessToken() async =>
      _cachedAccess ?? await _storage.read(key: _accessKey);

  @override
  Future<String?> readRefreshToken() async =>
      _cachedRefresh ?? await _storage.read(key: _refreshKey);

  @override
  Future<void> save(
      {required String accessToken, required String refreshToken}) async {
    _cachedAccess = accessToken;
    _cachedRefresh = refreshToken;
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
  }

  @override
  Future<void> clear() async {
    _cachedAccess = null;
    _cachedRefresh = null;
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}
