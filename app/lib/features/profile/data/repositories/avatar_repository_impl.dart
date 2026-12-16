import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/repositories/avatar_repository.dart';
import '../datasources/avatar_supabase_gateway.dart';

/// The avatar repository: the gateway's failures, said in the app's own words.
class AvatarRepositoryImpl implements AvatarRepository {
  const AvatarRepositoryImpl(this._gateway);

  final AvatarSupabaseGateway _gateway;

  @override
  Future<String> upload(
      {required Uint8List bytes, required String extension}) async {
    try {
      return await _gateway.upload(bytes: bytes, extension: extension);
    } on StorageException catch (e) {
      throw AppException(e.message, code: 'storage');
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    }
  }
}
