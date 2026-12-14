import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/coach_application.dart';

/// `public.coach_applications` and the private `coach-docs` bucket.
///
/// The app writes `status = 'pending'` and nothing else. It has no path to
/// 'approved': that is what approve_coach_application() is for, and the execute
/// grant on it is revoked from every app-facing role.
class CoachApplicationRemoteDataSource {
  const CoachApplicationRemoteDataSource(this._client);

  final SupabaseClient _client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('not signed in');
    return id;
  }

  Future<CoachApplication?> mine() async {
    final rows = await _client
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
      dateOfBirth: r['date_of_birth'] == null
          ? null
          : DateTime.tryParse(r['date_of_birth'] as String),
      country: r['country'] as String?,
      specialities: (r['specialities'] as List?)?.cast<String>() ?? const [],
      yearsExperience: r['years_experience'] as int?,
      certifications: r['certifications'] as String?,
      bio: r['bio'] as String?,
      verificationPath: r['verification_path'] as String?,
      status: CoachApplication.statusFromWire(r['status'] as String),
      reviewNote: r['review_note'] as String?,
    );
  }

  Future<void> save(CoachApplication a) async {
    await _client
        .from('coach_applications')
        .upsert(coachApplicationRow(a, _userId), onConflict: 'user_id');
  }

  Future<String> uploadVerification({
    required List<int> bytes,
    required String extension,
  }) async {
    final path = '$_userId/${DateTime.now().microsecondsSinceEpoch}.$extension';
    await _client.storage.from('coach-docs').uploadBinary(
          path,
          Uint8List.fromList(bytes),
        );
    return path;
  }

  Future<void> submit() async {
    await _client.from('coach_applications').update({
      'status': 'pending',
      'submitted_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('user_id', _userId);
  }
}

/// The exact row the app writes to public.coach_applications.
///
/// It carries no `status`: the column defaults to 'draft', and the transition
/// guard in 16-coach-applications.sql only ever lets the app ask for 'draft' or
/// 'pending'. The one place the app sets 'pending' is [submit], with the
/// submitted_at stamp. A unit test pins this column list so it cannot drift
/// away from the table.
Map<String, dynamic> coachApplicationRow(CoachApplication a, String userId) => {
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
