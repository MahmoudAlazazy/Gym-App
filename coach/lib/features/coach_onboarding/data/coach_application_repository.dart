import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/write_result.dart';
import '../domain/entities/coach_application.dart';

/// His application to teach on the platform: the same
/// `public.coach_applications` row the client app used to write.
///
/// The app can only ever put this row in `draft` or `pending`. `approved` is set
/// by approve_coach_application() and nothing else, which is what the whole
/// approval gate rests on.
abstract class CoachApplicationRepository {
  /// True when there is an account signed in, which is what an application row
  /// has to belong to.
  bool get hasSession;

  Future<CoachApplication?> loadMine();

  Future<void> save(CoachApplication application);

  Future<void> submit();

  /// Stores the verification document in the private `coach-docs` bucket and
  /// returns its path.
  Future<String> uploadDocument({required List<int> bytes, required String extension});

  /// Creates the account the application belongs to. Returns true when there is
  /// a session afterwards; false means the project wants the email confirmed
  /// first.
  Future<bool> createAccount({required String email, required String password});

  /// Finishes the signup with the code from the mail. True means the account
  /// now exists and the session is kept.
  Future<bool> verifyEmailCode({required String email, required String code});

  /// Sends a fresh code to an address that is still waiting.
  Future<void> resendVerificationCode(String email);
}

class SupabaseCoachApplicationRepository implements CoachApplicationRepository {
  SupabaseCoachApplicationRepository(this._db);

  final SupabaseClient _db;

  @override
  bool get hasSession => _db.auth.currentUser != null;

  String get _userId {
    final id = _db.auth.currentUser?.id;
    if (id == null) throw StateError('not signed in');
    return id;
  }

  @override
  Future<CoachApplication?> loadMine() async {
    final rows = await _db
        .from('coach_applications')
        .select('full_name, email, phone, date_of_birth, country, specialities, '
            'years_experience, certifications, bio, verification_path, status, '
            'review_note')
        .eq('user_id', _userId)
        .limit(1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return CoachApplication(
      fullName: r['full_name'] as String?,
      email: r['email'] as String?,
      phone: r['phone'] as String?,
      dateOfBirth:
          r['date_of_birth'] == null ? null : DateTime.tryParse(r['date_of_birth'] as String),
      country: r['country'] as String?,
      specialities: (r['specialities'] as List?)?.cast<String>() ?? const [],
      yearsExperience: r['years_experience'] as int?,
      certifications: r['certifications'] as String?,
      bio: r['bio'] as String?,
      verificationPath: r['verification_path'] as String?,
      status: CoachApplication.statusFromWire(r['status'] as String? ?? 'draft'),
      reviewNote: r['review_note'] as String?,
    );
  }

  @override
  Future<void> save(CoachApplication application) async {
    await _db.from('coach_applications').upsert(
          _row(application, _userId),
          onConflict: 'user_id',
        );
  }

  @override
  Future<void> submit() async {
    await requireWritten(
      _db.from('coach_applications').update({
        'status': 'pending',
        'submitted_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', _userId).select('user_id'),
      'the application',
    );
  }

  @override
  Future<String> uploadDocument({required List<int> bytes, required String extension}) async {
    final path = '$_userId/${DateTime.now().microsecondsSinceEpoch}.$extension';
    await _db.storage.from('coach-docs').uploadBinary(path, Uint8List.fromList(bytes));
    return path;
  }

  @override
  Future<bool> createAccount({required String email, required String password}) async {
    final response = await _db.auth.signUp(email: email.trim(), password: password);
    return response.session != null;
  }

  @override
  Future<bool> verifyEmailCode(
      {required String email, required String code}) async {
    final response = await _db.auth.verifyOTP(
      type: OtpType.signup,
      email: email.trim(),
      token: code.trim(),
    );
    return response.session != null;
  }

  @override
  Future<void> resendVerificationCode(String email) =>
      _db.auth.resend(type: OtpType.signup, email: email.trim());

  /// The exact row the app writes. It carries no status: the column defaults to
  /// 'draft' and the transition guard only lets the app ask for draft or pending.
  static Map<String, dynamic> _row(CoachApplication a, String userId) => {
        'user_id': userId,
        'full_name': a.fullName,
        'email': a.email,
        'phone': a.phone,
        'date_of_birth': a.dateOfBirth?.toIso8601String().substring(0, 10),
        'country': a.country,
        'specialities': a.specialities,
        'years_experience': a.yearsExperience,
        'certifications': a.certifications,
        'bio': a.bio,
        'verification_path': a.verificationPath,
      };
}
