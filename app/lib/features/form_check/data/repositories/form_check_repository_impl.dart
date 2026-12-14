import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/services/document_picker.dart';
import '../../domain/entities/form_check_clip.dart';
import '../../domain/repositories/form_check_repository.dart';
import '../datasources/form_check_remote_data_source.dart';

class FormCheckRepositoryImpl implements FormCheckRepository {
  const FormCheckRepositoryImpl(this._remote);

  final FormCheckRemoteDataSource _remote;

  @override
  Future<FormCheckClip> send({
    required String exerciseName,
    required PickedDocument clip,
  }) async {
    try {
      return await _remote.send(exerciseName: exerciseName, clip: clip);
    } on AppException {
      rethrow;
    } on StorageException catch (e) {
      throw AppException(e.message, code: e.statusCode ?? 'storage');
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }
}
