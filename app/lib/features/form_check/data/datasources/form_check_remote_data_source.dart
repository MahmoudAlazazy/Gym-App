import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/services/document_picker.dart';
import '../../domain/entities/form_check_clip.dart';
import '../repositories/form_check_repository_impl.dart';
import 'form_check_supabase_gateway.dart';

/// Kept for the older call site: sends a clip in one step through the gateway.
/// New code uses the repository's two steps so a retry cannot duplicate a row.
class FormCheckRemoteDataSource {
  FormCheckRemoteDataSource(SupabaseClient client)
      : _repository = FormCheckRepositoryImpl(FormCheckSupabaseGateway(client));

  final FormCheckRepositoryImpl _repository;

  Future<FormCheckClip> send({
    required String exerciseName,
    required PickedDocument clip,
    int? durationSeconds,
    String? note,
  }) async {
    final path = await _repository.uploadClip(clip);
    return _repository.saveClip(
      storagePath: path,
      exerciseName: exerciseName,
      durationSeconds: durationSeconds,
      note: note,
    );
  }
}
