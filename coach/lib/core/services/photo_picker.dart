import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// A photo the coach picked, ready to upload.
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.extension});

  final Uint8List bytes;
  final String extension;
}

/// Picks one photo from the device gallery.
///
/// The size is capped before it leaves the phone: a meal photo does not need to
/// be twelve megapixels to be useful, and the bucket has a size limit.
abstract final class PhotoPickerService {
  static Future<PickedPhoto?> pick() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final name = file.name;
    final dot = name.lastIndexOf('.');
    final extension = dot == -1 ? 'jpg' : name.substring(dot + 1).toLowerCase();
    return PickedPhoto(bytes: bytes, extension: extension);
  }
}
