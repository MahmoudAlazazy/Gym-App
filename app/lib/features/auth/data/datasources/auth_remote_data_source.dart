import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/app_user.dart';
import 'auth_data_source.dart';

/// `auth.users` for the credentials, `public.profiles` for who the person is.
///
/// The role is read back from the profile row on every sign-in: that is the
/// only place it is trusted, because the row is written by a trigger and the
/// app cannot set it.
class AuthRemoteDataSource implements AuthDataSource {
  const AuthRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const _columns = 'id, role, full_name, phone, avatar_url';

  /// Registered in the project's redirect allow-list and declared in the
  /// Android manifest. One constant, so the three cannot drift apart.
  static const String confirmRedirect = 'fitclub://confirm';

  @override
  Future<AppUser?> current() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return _profileOf(user.id);
  }

  @override
  Future<AppUser> signIn(
      {required String email, required String password}) async {
    final response = await _client.auth
        .signInWithPassword(email: email.trim(), password: password);
    final user = response.user;
    if (user == null) {
      throw const AppException('Sign in returned no user.', code: 'auth');
    }
    final profile = await _profileOf(user.id);
    if (profile == null) {
      throw const AppException(
        'Signed in, but the profile row is missing. Run the sign-up trigger.',
        code: 'no-profile',
      );
    }
    return profile;
  }

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) async {
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      // Straight back into the app, not to a web page: this is the address the
      // confirmation link opens.
      emailRedirectTo: confirmRedirect,
      data: <String, dynamic>{
        if (fullName != null && fullName.trim().isNotEmpty)
          'full_name': fullName.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      },
    );
    final user = response.user;
    if (response.session == null || user == null) {
      return const SignUpOutcome(needsConfirmation: true);
    }
    final profile = await _profileOf(user.id);
    if (profile == null) {
      return const SignUpOutcome(needsConfirmation: true);
    }
    return SignUpOutcome(user: profile, needsConfirmation: false);
  }

  @override
  Future<AppUser> verifyEmail(
      {required String email, required String code}) async {
    final response = await _client.auth.verifyOTP(
      type: OtpType.signup,
      email: email.trim(),
      token: code.trim(),
    );
    final user = response.user;
    if (user == null) {
      throw const AppException(
          'The code was accepted but no session came back.',
          code: 'no-user');
    }
    final profile = await _profileOf(user.id);
    if (profile == null) {
      throw const AppException('Confirmed, but the profile row is missing.',
          code: 'no-profile');
    }
    return profile;
  }

  @override
  Future<void> resendVerification({required String email}) =>
      _client.auth.resend(type: OtpType.signup, email: email.trim());

  @override
  Future<void> forgotPassword({required String email}) =>
      _client.auth.resetPasswordForEmail(email.trim());

  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {
    // Supabase spends the code here and leaves a recovery session behind, which
    // is what lets the password be changed on the next step.
    await _client.auth.verifyOTP(
        type: OtpType.recovery, email: email.trim(), token: code.trim());
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    // A code is single use: verify it only when the screen did not already.
    if (_client.auth.currentSession == null) {
      await verifyResetCode(email: email, code: code);
    }
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  @override
  Future<AppUser> updateProfile({String? fullName, String? phone}) async {
    final current = _client.auth.currentUser;
    if (current == null) {
      throw const AppException('No session to save into.', code: 'auth');
    }
    final patch = <String, dynamic>{
      if (fullName != null) 'full_name': fullName,
      // An empty field is "no number on file", which is null, not ''.
      if (phone != null) 'phone': phone.isEmpty ? null : phone,
    };
    final List<Map<String, dynamic>> rows = await _client
        .from('profiles')
        .update(patch)
        .eq('id', current.id)
        .select(_columns);
    if (rows.isEmpty) {
      throw const AppException(
        'Saved, but the profile row did not come back.',
        code: 'no-profile',
      );
    }
    return _map(rows.first);
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  /// Deleting an account is the FIT CLUB server's job: it is the only place that
  /// can end every session and keep the address bound to the deleted row. A
  /// build with no server says so rather than pretending it worked.
  @override
  Future<void> deleteAccount({required String password}) async {
    throw const AppException(
      'Deleting an account needs the FIT CLUB server.',
      code: 'not_supported',
    );
  }

  Future<AppUser?> _profileOf(String id) async {
    final List<Map<String, dynamic>> rows =
        await _client.from('profiles').select(_columns).eq('id', id).limit(1);
    if (rows.isEmpty) return null;
    return _map(rows.first);
  }

  AppUser _map(Map<String, dynamic> row) {
    final role = UserRole.parse(row['role'] as String?);
    if (role == null) {
      throw AppException(
        'The profile carries an unknown role "${row['role']}".',
        code: 'role',
      );
    }
    return AppUser(
      id: row['id'] as String,
      role: role,
      fullName: row['full_name'] as String?,
      phone: row['phone'] as String?,
      avatarUrl: row['avatar_url'] as String?,
    );
  }
}
