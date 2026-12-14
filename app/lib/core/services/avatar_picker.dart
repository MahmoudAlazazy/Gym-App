import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// A photo he chose, already small enough to send.
class PickedAvatar {
  const PickedAvatar({required this.bytes, required this.extension});

  final Uint8List bytes;

  /// 'jpg' or 'png': the avatars bucket accepts jpeg, png and webp only.
  final String extension;
}

/// Picking a profile photo, and shrinking it before it leaves the phone.
///
/// The resize happens in the platform picker, not after the bytes arrive, so a
/// 12 megapixel photo never enters Dart memory and never goes up the wire: the
/// image comes back at most [side] pixels on its long edge and re-encoded at
/// [quality]. The bucket's own limit is 4 MB, and this keeps a photo two orders
/// of magnitude under it.
class AvatarPicker {
  const AvatarPicker();

  /// The avatars bucket refuses anything larger, so it is checked here too.
  static const maxBytes = 4 * 1024 * 1024;

  /// Long edge of the uploaded photo. A profile photo is drawn at most 200
  /// logical pixels wide on the largest screen this app runs on.
  static const side = 512;
  static const quality = 85;

  Future<PickedAvatar?> pick() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: side.toDouble(),
      maxHeight: side.toDouble(),
      imageQuality: quality,
      requestFullMetadata: false,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.length > maxBytes) {
      throw StateError('photo too large: ${bytes.length} bytes');
    }
    final name = file.name.toLowerCase();
    return PickedAvatar(
      bytes: bytes,
      extension: name.endsWith('.png') ? 'png' : 'jpg',
    );
  }
}
