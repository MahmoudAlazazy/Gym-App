
import '../../../core/error/app_exception.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/token_store.dart';
import '../domain/entities/coach_application.dart';
import '../../../core/network/mime_type.dart';
import 'coach_application_repository.dart';

/// The coach's application through the API.
///
/// The API keeps one draft per coach while the form is being filled, and turns
/// that draft into the pending application when the coach submits. Status is
/// never sent by the app: the server owns the draft/pending/approved states, so
/// nothing here can approve anybody.
class ApiCoachApplicationRepository implements CoachApplicationRepository {
  ApiCoachApplicationRepository(this._api, this._tokens);

  final ApiClient _api;
  final TokenStore _tokens;

  /// The session flag lives in the one token store the whole app shares, so
  /// this reads it instead of keeping a second copy of the same answer.
  @override
  bool get hasSession => _tokens is SessionAwareTokenStore && _tokens.hasSession;

  int? _int(Object? v) => v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);

  CoachApplication _application(Map<String, dynamic> row) => CoachApplication(
        fullName: row['full_name'] as String?,
        email: row['email'] as String?,
        phone: row['phone'] as String?,
        dateOfBirth: row['date_of_birth'] == null
            ? null
            : DateTime.tryParse((row['date_of_birth'] as String).substring(0, 10)),
        country: row['country'] as String?,
        specialities: (row['specialities'] as List<dynamic>? ?? const <dynamic>[]).whereType<String>().toList(),
        yearsExperience: _int(row['years_experience']),
        certifications: row['certifications'] as String?,
        bio: row['bio'] as String?,
        verificationPath: row['verification_url'] as String?,
        status: CoachApplication.statusFromWire(row['status'] as String? ?? 'draft'),
        reviewNote: row['review_note'] as String?,
      );

  @override
  Future<CoachApplication?> loadMine() async {
    final data = await _api.get('/api/v1/coach/application');
    if (data is! Map<String, dynamic>) return null;
    final row = (data['draft'] ?? data['latest']) as Map<String, dynamic>?;
    if (row == null) return null;
    return _application(row);
  }

  @override
  Future<void> save(CoachApplication application) async {
    await _api.put('/api/v1/coach/application/draft', body: _body(application));
  }

  @override
  Future<void> submit() async {
    final draft = await loadMine();
    if (draft == null) throw StateError('there is no application to send');
    await _api.post('/api/v1/coach/application', body: {
      ..._body(draft),
      'full_name': draft.fullName,
      'email': draft.email,
      'phone': draft.phone,
      'date_of_birth': _date(draft.dateOfBirth),
      'country': draft.country,
      'specialities': draft.specialities,
      'years_experience': draft.yearsExperience ?? 0,
      'bio': draft.bio,
      'verification_url': draft.verificationPath,
    });
  }

  Map<String, Object?> _body(CoachApplication a) => {
        if (a.fullName != null) 'full_name': a.fullName,
        if (a.email != null) 'email': a.email,
        if (a.phone != null) 'phone': a.phone,
        if (a.dateOfBirth != null) 'date_of_birth': _date(a.dateOfBirth),
        if (a.country != null) 'country': a.country,
        if (a.specialities.isNotEmpty) 'specialities': a.specialities,
        if (a.yearsExperience != null) 'years_experience': a.yearsExperience,
        if (a.certifications != null) 'certifications': a.certifications,
        if (a.bio != null) 'bio': a.bio,
        if (a.verificationPath != null) 'verification_url': a.verificationPath,
      };

  static String? _date(DateTime? date) => date == null
      ? null
      : '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';

  @override
  Future<String> uploadDocument({required List<int> bytes, required String extension}) async {
    final data = await _api.uploadFile(
      '/api/v1/uploads',
      bytes: bytes,
      filename: 'certificate.$extension',
      contentType: mimeForExtension(extension),
    );
    final url = data is Map<String, dynamic> ? data['url'] as String? : null;
    if (url == null) throw StateError('the upload returned no URL');
    return url;
  }

  /// Creates the coach account and keeps the session it returns.
  ///
  /// The pair has to be stored here, not just checked: the document upload and
  /// the application that follow ride on that bearer, so an account created
  /// without it would leave the flow unable to finish what it started.
  @override
  Future<bool> createAccount({required String email, required String password}) async {
    final address = email.trim();
    final Object? data;
    try {
      data = await _api.post(
        '/api/v1/auth/register',
        authenticated: false,
        body: {'email': address, 'password': password, 'role': 'coach'},
      );
    } on AppException catch (error) {
      if (error.code != 'email_already_registered') rethrow;
      // The address already has an account. If it is his - the same password
      // opens it - the flow carries on with that account instead of dead-ending
      // on a step that can never succeed: a first attempt that got as far as
      // creating the account and no further leaves exactly this state behind.
      return await _signInInstead(address, password);
    }
    return _keepTokens(data);
  }

  /// The second half of a registration whose address is taken: prove the account
  /// is his, and continue on it. A wrong password here is not a new account, so
  /// the original answer stands and the screen says the address is taken.
  Future<bool> _signInInstead(String email, String password) async {
    try {
      final data = await _api.post(
        '/api/v1/auth/login',
        authenticated: false,
        body: {'email': email, 'password': password},
      );
      return await _keepTokens(data);
    } on AppException {
      return false;
    }
  }

  /// Keeps the pair the API answered with, so the document upload and the
  /// application that follow ride on that bearer.
  Future<bool> _keepTokens(Object? data) async {
    if (data is! Map<String, dynamic>) return false;
    final tokens = data['tokens'] is Map<String, dynamic>
        ? data['tokens'] as Map<String, dynamic>
        : data;
    final access = tokens['access_token'];
    if (access is! String || access.isEmpty) return false;
    final refresh = tokens['refresh_token'];
    await _tokens.save(accessToken: access, refreshToken: refresh is String ? refresh : '');
    return true;
  }
}
