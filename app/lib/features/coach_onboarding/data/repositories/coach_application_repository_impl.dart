import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/coach_application.dart';
import '../../domain/repositories/coach_application_repository.dart';
import '../datasources/coach_application_remote_data_source.dart';

/// The repository the app uses. Its one job beyond passing calls through is to
/// turn whatever the backend throws into an [AppException] the UI can show:
/// a row-level-security refusal, a check constraint, a missing bucket and a
/// dropped connection all arrive here as the same shape, with the provider's
/// own message kept so a failure is never silent and never a mystery.
class CoachApplicationRepositoryImpl implements CoachApplicationRepository {
  const CoachApplicationRepositoryImpl(this._remote);

  final CoachApplicationRemoteDataSource _remote;

  @override
  Future<CoachApplication?> mine() => _guard(_remote.mine);

  @override
  Future<void> save(CoachApplication application) => _guard(() => _remote.save(application));

  @override
  Future<String> uploadVerification({
    required List<int> bytes,
    required String extension,
  }) =>
      _guard(() => _remote.uploadVerification(bytes: bytes, extension: extension));

  @override
  Future<void> submit() => _guard(_remote.submit);

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on PostgrestException catch (e) {
      // e.g. 'new row violates row-level security policy' (42501) or a check
      // constraint (23514). The provider's code goes with it.
      throw AppException(e.message, code: e.code ?? 'backend');
    } on StorageException catch (e) {
      throw AppException(e.message, code: 'storage');
    } on AuthException catch (e) {
      throw AppException(e.message, code: 'auth');
    } on StateError catch (e) {
      throw AppException(e.message, code: 'not-signed-in');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }
}
