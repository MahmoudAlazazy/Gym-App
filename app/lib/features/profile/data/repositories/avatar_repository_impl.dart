import 'dart:typed_data';


import '../../../../core/error/repository_guard.dart';
import '../../domain/repositories/avatar_repository.dart';
import '../datasources/avatar_data_source.dart';

/// The avatar repository: the gateway's failures, said in the app's own words.
class AvatarRepositoryImpl implements AvatarRepository {
  const AvatarRepositoryImpl(this._gateway);

  final AvatarDataSource _gateway;

  @override
  Future<String> upload(
      {required Uint8List bytes, required String extension}) async {
    return guardRepository(() async {
      return await _gateway.upload(bytes: bytes, extension: extension);
    });
  }
}
