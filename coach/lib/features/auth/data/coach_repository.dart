import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/write_result.dart';
import '../domain/coach_application_state.dart';
import '../domain/coach_profile.dart';

/// The coach's account: who is signed in, his profile row, and his public coach
/// row. Nothing here decides what he may do; the database policies do.
abstract class CoachRepository {
  CoachProfile? get cachedProfile;

  Future<CoachProfile?> loadSignedIn();

  Future<CoachProfile> signIn({required String email, required String password});

  Future<void> signOut();

  /// Emails a six-digit recovery code to a coach address.
  Future<void> forgotPassword(String email);

  /// Checks the code on its own, before the app asks for a new password.
  Future<void> verifyResetCode({required String email, required String code});

  /// Sets a new password from that code. The caller signs in after it.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });

  Future<CoachProfile> saveProfile({
    String? fullName,
    String? phone,
    String? headline,
    String? bio,
    String? specialty,
    String? city,
    int? yearsExperience,
  });

  Future<String> uploadAvatar({required Uint8List bytes, required String extension});
}

class SupabaseCoachRepository implements CoachRepository {
  SupabaseCoachRepository(this._db);

  final SupabaseClient _db;
  CoachProfile? _cached;

  @override
  CoachProfile? get cachedProfile => _cached;

  @override
  Future<CoachProfile?> loadSignedIn() async {
    final user = _db.auth.currentUser;
    if (user == null) return null;
    return _load(user.id);
  }

  @override
  Future<CoachProfile> signIn({required String email, required String password}) async {
    final response = await _db.auth.signInWithPassword(email: email.trim(), password: password);
    final user = response.user;
    if (user == null) {
      throw StateError('sign-in returned no user');
    }
    final profile = await _load(user.id);
    if (profile == null) {
      await _db.auth.signOut();
      throw StateError('no profile row for this account');
    }
    return profile;
  }

  @override
  Future<void> forgotPassword(String email) =>
      _db.auth.resetPasswordForEmail(email.trim());

  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {
    // Supabase spends the code here and leaves a recovery session behind, which
    // is what lets the password be changed on the next step.
    await _db.auth.verifyOTP(
      type: OtpType.recovery,
      email: email.trim(),
      token: code.trim(),
    );
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    // A code is single use: verify it only when the screen did not already.
    if (_db.auth.currentSession == null) {
      await verifyResetCode(email: email, code: code);
    }
    await _db.auth.updateUser(UserAttributes(password: newPassword));
  }

  @override
  Future<void> signOut() async {
    _cached = null;
    await _db.auth.signOut();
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
    final id = _requireUserId();
    await requireWritten(
      _db.from('profiles').update({
        if (fullName != null) 'full_name': fullName,
        if (phone != null) 'phone': phone,
      }).eq('id', id).select('id'),
      'the profile',
    );

    // The public coach row may not exist yet for an account created before the
    // coach role was switched on; create it rather than fail the save.
    await _db.from('coaches').upsert({
      'id': id,
      if (headline != null) 'headline': headline,
      if (bio != null) 'bio': bio,
      if (specialty != null) 'specialty': specialty,
      if (city != null) 'city': city,
      if (yearsExperience != null) 'years_experience': yearsExperience,
    }, onConflict: 'id');

    final profile = await _load(id);
    if (profile == null) throw StateError('profile disappeared after save');
    return profile;
  }

  @override
  Future<String> uploadAvatar({required Uint8List bytes, required String extension}) async {
    final id = _requireUserId();
    final path = '$id/${DateTime.now().millisecondsSinceEpoch}.$extension';
    await _db.storage.from('avatars').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: _mime(extension), upsert: true),
        );
    final url = _db.storage.from('avatars').getPublicUrl(path);
    await requireWritten(
      _db.from('profiles').update({'avatar_url': url}).eq('id', id).select('id'),
      'the avatar',
    );
    _cached = _cached?.copyWith(avatarUrl: url);
    return url;
  }

  Future<CoachProfile?> _load(String id) async {
    final row = await _db
        .from('profiles')
        .select('id, role, full_name, phone, avatar_url')
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;

    Map<String, dynamic>? coach;
    try {
      coach = await _db
          .from('coaches')
          .select('headline, bio, specialty, city, years_experience, rating, clients_count, is_listed')
          .eq('id', id)
          .maybeSingle();
    } on PostgrestException {
      coach = null;
    }

    // His application row, if he ever started one. RLS lets him read only his
    // own row; an older project without the table simply has none.
    CoachApplicationState? application;
    try {
      final row2 = await _db
          .from('coach_applications')
          .select('status, submitted_at, reviewed_at, review_note')
          .eq('user_id', id)
          .maybeSingle();
      if (row2 != null) application = CoachApplicationState.fromRow(row2);
    } on PostgrestException {
      application = null;
    }

    final profile = CoachProfile(
      id: row['id'] as String,
      role: (row['role'] as String?) ?? 'client',
      fullName: row['full_name'] as String?,
      phone: row['phone'] as String?,
      avatarUrl: row['avatar_url'] as String?,
      headline: coach?['headline'] as String?,
      bio: coach?['bio'] as String?,
      specialty: coach?['specialty'] as String?,
      city: coach?['city'] as String?,
      yearsExperience: (coach?['years_experience'] as num?)?.toInt(),
      rating: (coach?['rating'] as num?)?.toDouble(),
      clientsCount: (coach?['clients_count'] as num?)?.toInt(),
      isListed: (coach?['is_listed'] as bool?) ?? true,
      application: application,
    );
    _cached = profile;
    return profile;
  }

  String _requireUserId() {
    final id = _db.auth.currentUser?.id;
    if (id == null) throw StateError('not signed in');
    return id;
  }

  static String _mime(String extension) => switch (extension.toLowerCase()) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
}
