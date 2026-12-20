import 'dart:typed_data';

/// Where a profile photo goes, and what comes back: the address the app then
/// shows. The bytes are the app's, the storage is not.
abstract interface class AvatarDataSource {
  Future<String> upload({required Uint8List bytes, required String extension});
}
