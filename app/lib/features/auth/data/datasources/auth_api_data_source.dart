import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/token_store.dart';
import '../../../../core/session/session_holder.dart';
import '../../domain/entities/app_user.dart';
import 'auth_data_source.dart';

/// The account endpoints of the FIT CLUB API.
///
/// This replaces the Supabase client for authentication: the API owns the
/// credentials, the confirmation email and the token pair. The app keeps the
/// pair in [TokenStore] and [ApiClient] attaches the access token to every
/// authenticated call and refreshes it once when it expires.
///
/// Nothing here trusts a role sent by the caller. The role comes back from the
/// server on every call and is read from `api.users` there.
class AuthApiDataSource implements AuthDataSource {
  const AuthApiDataSource(this._api, this._tokens);

  final ApiClient _api;
  final TokenStore _tokens;

  static const _registerPath = '/api/v1/auth/register';
  static const _verifyPath = '/api/v1/auth/verify-email';
  static const _resendPath = '/api/v1/auth/resend-verification';
  static const _loginPath = '/api/v1/auth/login';
  static const _logoutPath = '/api/v1/auth/logout';
  static const _mePath = '/api/v1/auth/me';

  /// The signed-in account, or null when there is no usable session.
  ///
  /// A 401 here means the refresh token is gone or revoked: the session layer
  /// has already been told through [ApiClient.onSessionExpired], so the app
  /// shows the walkthrough instead of an error.
  @override
  Future<AppUser?> current() async {
    final access = await _tokens.readAccessToken();
    if (access == null || access.isEmpty) return null;
    final data = await _api.get(_mePath);
    return _userOf(data);
  }

  @override
  Future<AppUser> signIn(
      {required String email, required String password}) async {
    final data = await _api.post(
      _loginPath,
      body: {'email': email.trim(), 'password': password},
      authenticated: false,
      // The deployed API sleeps when it is idle and takes tens of seconds to
      // wake. One attempt gave up while the instance was still booting, which
      // read on the phone as a sign-in that hangs and then fails; a sign-in is
      // safe to repeat, so it gets the same second chance a read does.
      attempts: 2,
    );
    final user = await _takeTokens(data);
    if (user == null) {
      throw const AppException(
        'Signed in, but the reply carried no account.',
        code: 'no-user',
      );
    }
    return user;
  }

  /// Creates the pending registration and asks the server to email a code.
  ///
  /// The account does not exist yet: the server creates it only when the code
  /// (or the emailed link) comes back. That is why this returns
  /// [SignUpOutcome.needsConfirmation] instead of a user.
  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
    UserRole role = UserRole.client,
  }) async {
    final data = await _api.post(
      _registerPath,
      body: {
        'email': email.trim(),
        'password': password,
        if (fullName != null && fullName.trim().isNotEmpty)
          'full_name': fullName.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        'role': role == UserRole.coach ? 'coach' : 'client',
      },
      authenticated: false,
    );
    // The server may answer with a session when it created the account straight
    // away (an environment with delivery switched off does this), so accept
    // tokens when they are there and fall back to "check your inbox" otherwise.
    final user = await _takeTokens(data);
    return SignUpOutcome(user: user, needsConfirmation: user == null);
  }

  /// Finishes a signup with the 6-digit code. Returns the signed-in account.
  @override
  Future<AppUser> verifyEmail(
      {required String email, required String code}) async {
    final data = await _api.post(
      _verifyPath,
      body: {'email': email.trim(), 'code': code.trim()},
      authenticated: false,
    );
    final user = await _takeTokens(data);
    if (user == null) {
      throw const AppException(
        'The email was confirmed, but the reply carried no account. Log in.',
        code: 'no-user',
      );
    }
    return user;
  }

  @override
  Future<void> resendVerification({required String email}) async {
    await _api.post(
      _resendPath,
      body: {'email': email.trim()},
      authenticated: false,
    );
  }

  @override
  Future<void> forgotPassword({required String email}) async {
    await _api.post(
      '/api/v1/auth/forgot-password',
      body: {'email': email.trim()},
      authenticated: false,
    );
  }

  /// The code is checked before the app asks for a password, so a wrong or
  /// expired code is refused while it is still on screen.
  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {
    await _api.post(
      '/api/v1/auth/verify-reset-code',
      body: {'email': email.trim(), 'code': code.trim()},
      authenticated: false,
    );
  }

  /// The reset endpoint answers without a session, so the caller signs in with
  /// the new password straight after - which is what makes the flow end signed
  /// in rather than at a login screen with no explanation.
  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await _api.post(
      '/api/v1/auth/reset-password',
      body: {
        'email': email.trim(),
        'code': code.trim(),
        'password': newPassword
      },
      authenticated: false,
    );
  }

  @override
  Future<void> signOut() async {
    final refresh = await _tokens.readRefreshToken();
    try {
      if (refresh != null && refresh.isNotEmpty) {
        await _api.post(
          _logoutPath,
          body: {'refresh_token': refresh},
          authenticated: false,
        );
      }
    } on AppException {
      // Signing out locally must succeed even when the server cannot be reached
      // or the token was already revoked.
    } finally {
      await _tokens.clear();
      SessionHolder.instance.signedOut();
    }
  }

  /// Stores the pair from a reply and returns the account it carried.
  Future<AppUser?> _takeTokens(Object? data) async {
    final map = _asMap(data);
    final access = map['access_token'];
    final refresh = map['refresh_token'];
    if (access is String &&
        refresh is String &&
        access.isNotEmpty &&
        refresh.isNotEmpty) {
      await _tokens.save(accessToken: access, refreshToken: refresh);
    }
    return _userOf(data);
  }

  /// `/auth/me` answers `{user: {...}}`; login and verify answer the user's
  /// fields beside the tokens. Accept either shape.
  AppUser? _userOf(Object? data) {
    final map = _asMap(data);
    final candidate = map['user'] is Map ? _asMap(map['user']) : map;
    final id = candidate['id'];
    final role = UserRole.parse(candidate['role'] as String?);
    if (id is! String || role == null) return null;
    SessionHolder.instance.signedIn(id);
    return AppUser(
      id: id,
      role: role,
      fullName: candidate['full_name'] as String?,
      phone: candidate['phone'] as String?,
      avatarUrl: candidate['avatar_url'] as String?,
    );
  }

  /// PATCH `/auth/me`. The server answers with the account as it now stands,
  /// which is what the profile screen paints instead of what was typed.
  @override
  Future<AppUser> updateProfile({String? fullName, String? phone}) async {
    final data = await _api.patch(_mePath, body: {
      if (fullName != null) 'full_name': fullName,
      if (phone != null) 'phone': phone,
    });
    final user = _userOf(data);
    if (user == null) {
      throw const AppException(
        'Saved, but the reply carried no account.',
        code: 'no-user',
      );
    }
    return user;
  }

  /// DELETE `/account`. The server takes the password as the confirmation, ends
  /// every session and soft deletes the row; the token pair on this device is
  /// cleared here so nothing keeps trying to use a dead session.
  @override
  Future<void> deleteAccount({required String password}) async {
    await _api.delete('/api/v1/account', body: {'password': password});
    await _tokens.clear();
  }

  Map<String, dynamic> _asMap(Object? data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return data.map((key, value) => MapEntry('$key', value));
    return const <String, dynamic>{};
  }
}
