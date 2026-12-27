import 'dart:typed_data';

import '../../../core/error/app_exception.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/token_store.dart';
import '../domain/coach_application_state.dart';
import '../domain/coach_profile.dart';
import 'coach_repository.dart';

/// The coach's account, read and written through the FIT CLUB API.
///
/// This is the same [CoachRepository] the app already talks to, so nothing above
/// it knows which authority answers. The API is the only authority here: sign-in,
/// the session, the profile and the password all go through it, and no screen
/// ends up with two sources for the same fact.
class ApiCoachRepository implements CoachRepository {
  ApiCoachRepository({required ApiClient api, required TokenStore tokens})
      : _api = api,
        _tokens = tokens;

  final ApiClient _api;
  final TokenStore _tokens;
  CoachProfile? _cached;

  @override
  CoachProfile? get cachedProfile => _cached;

  @override
  Future<CoachProfile?> loadSignedIn() async {
    final token = await _tokens.readAccessToken();
    if (token == null || token.isEmpty) return null;
    try {
      return await _load();
    } on AppException catch (error) {
      // A stored token the server no longer accepts is the same as signed out.
      if (error.code == 'session_expired') {
        // The client clears the pair only when the server actually refused the
        // refresh. A pair still in the store means the refresh never got an
        // answer - a sleeping server, a dropped connection - and that is not a
        // sign-out: the session is kept and the gate offers the retry.
        final kept = await _tokens.readAccessToken();
        if (kept != null && kept.isNotEmpty) {
          throw const AppException('The server did not answer.', code: 'timeout');
        }
        _cached = null;
        return null;
      }
      if (error.code == 'auth' || error.code == 'unauthorized') {
        await _tokens.clear();
        _cached = null;
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<CoachProfile> signIn({required String email, required String password}) async {
    final data = await _api.post(
      '/api/v1/auth/login',
      body: {'email': email.trim(), 'password': password},
      authenticated: false,
    );
    if (data is! Map<String, dynamic>) {
      throw const AppException('Sign-in returned no session.', code: 'auth');
    }
    final access = data['access_token'];
    final refresh = data['refresh_token'];
    if (access is! String || refresh is! String) {
      throw const AppException('Sign-in returned no session.', code: 'auth');
    }
    await _tokens.save(accessToken: access, refreshToken: refresh);
    try {
      return await _load();
    } on AppException catch (error) {
      // Signed in, but this account is not a coach. The gate has to say that
      // rather than show an empty dashboard, so it gets a profile that carries
      // the real role instead of an error.
      if (error.code == 'role_forbidden' || error.code == 'coach_not_approved') {
        final user = data['user'];
        final id = user is Map ? user['id'] as String? : null;
        return CoachProfile(id: id ?? '', role: 'client');
      }
      await _tokens.clear();
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    final refresh = await _tokens.readRefreshToken();
    _cached = null;
    await _tokens.clear();
    if (refresh == null || refresh.isEmpty) return;
    try {
      await _api.post('/api/v1/auth/logout', body: {'refresh_token': refresh}, authenticated: false);
    } on AppException {
      // The local session is gone either way; a refused revoke must not keep the
      // coach inside the app.
    }
  }

  @override
  Future<CoachProfile> saveProfile({
    String? fullName,
    String? phone,
    String? headline,
    String? bio,
    String? specialty,
    String? city,
    int? yearsExperience,
  }) async {
    await _api.patch('/api/v1/coach/me', body: {
      if (fullName != null) 'full_name': fullName,
      if (phone != null) 'phone': phone,
      if (headline != null) 'headline': headline,
      if (bio != null) 'bio': bio,
      if (specialty != null) 'specialty': specialty,
      if (city != null) 'city': city,
      if (yearsExperience != null) 'years_experience': yearsExperience,
    });
    return _load();
  }

  @override
  Future<String> uploadAvatar({required Uint8List bytes, required String extension}) async {
    final data = await _api.upload(
      '/api/v1/uploads',
      bytes: bytes,
      filename: 'avatar.$extension',
    );
    final url = data is Map<String, dynamic> ? data['url'] as String? : null;
    if (url == null) throw const AppException('The upload did not return a URL.', code: 'upload');
    await _api.patch('/api/v1/coach/me', body: {'avatar_url': url});
    _cached = await _load();
    return url;
  }

  @override
  Future<void> forgotPassword(String email) async {
    await _api.post(
      '/api/v1/auth/forgot-password',
      body: {'email': email.trim()},
      authenticated: false,
    );
  }

  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {
    await _api.post(
      '/api/v1/auth/verify-reset-code',
      body: {'email': email.trim(), 'code': code.trim()},
      authenticated: false,
    );
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await _api.post(
      '/api/v1/auth/reset-password',
      // The field is `password`: the API's schema refuses an unknown
      // `new_password`, which is why this call used to fail with a validation
      // error instead of changing anything.
      body: {'email': email.trim(), 'code': code.trim(), 'password': newPassword},
      authenticated: false,
    );
    // No session here: the screen sends him to the sign-in form with the
    // address filled in, so he signs in with the password he just chose.
  }

  /// No application row: the coaches row still says whether he may work. An
  /// approved coach keeps a null application, which is what the gate reads as
  /// "nothing outstanding".
  CoachApplicationState? _applicationFromApproval(Object? approval) {
    if (approval is! String || approval.isEmpty || approval == 'approved') return null;
    return CoachApplicationState(status: CoachApplicationState.statusFromWire(approval));
  }

  Future<CoachProfile> _load() async {
    final data = await _api.get('/api/v1/coach/me');
    final profile = _profileFrom(data);
    _cached = profile;
    return profile;
  }

  /// The `/coach/me` payload carries the account, the public coach row and the
  /// application. Every field may be absent, and an absent one stays null so the
  /// screen shows a dash rather than an invented value.
  CoachProfile _profileFrom(Object? data) {
    if (data is! Map<String, dynamic>) {
      throw const AppException('The profile answer was not readable.', code: 'bad_payload');
    }
    final user = (data['user'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    final coach = (data['coach'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    final application = (data['application'] as Map?)?.cast<String, dynamic>();
    int? asInt(Object? value) => value is int ? value : (value is num ? value.toInt() : null);
    double? asDouble(Object? value) => value is num ? value.toDouble() : null;
    return CoachProfile(
      id: (user['id'] as String?) ?? (coach['user_id'] as String?) ?? '',
      fullName: user['full_name'] as String?,
      phone: user['phone'] as String?,
      avatarUrl: user['avatar_url'] as String?,
      role: 'coach',
      headline: coach['headline'] as String?,
      bio: coach['bio'] as String?,
      specialty: coach['specialty'] as String?,
      city: coach['city'] as String?,
      yearsExperience: asInt(coach['years_experience']),
      rating: asDouble(coach['rating']),
      clientsCount: asInt(coach['clients_count']),
      isListed: coach['is_listed'] as bool? ?? true,
      // The coaches row is the authority on approval, not the application row:
      // a coach created through the API has a pending coaches row and no
      // application yet, and the gate must show him waiting rather than open a
      // dashboard every save would be refused in. An approved coach is open
      // even when an empty draft application is sitting beside his row, which
      // is what a save that never submitted leaves behind: the approval is the
      // decision, and the draft is not a second opinion on it.
      application: coach['approval_status'] == 'approved'
          ? null
          : application != null
              ? CoachApplicationState.fromRow(application)
              : _applicationFromApproval(coach['approval_status']),
    );
  }
}

/// The upload call the API needs: multipart, the same bearer, the same envelope.
extension ApiClientUpload on ApiClient {
  Future<Object?> upload(String path, {required List<int> bytes, required String filename}) =>
      uploadFile(path, bytes: bytes, filename: filename);
}
