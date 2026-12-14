import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// A document the applicant chose, with the bytes already read.
class PickedDocument {
  const PickedDocument({
    required this.name,
    required this.extension,
    required this.bytes,
  });

  final String name;
  final String extension;
  final Uint8List bytes;
}

/// What the screen shows once a document is stored: the bucket path and the
/// name the applicant recognises.
class StoredDocument {
  const StoredDocument({required this.path, required this.name});

  final String path;
  final String name;
}

/// Opens the platform file picker for the document types the coach-docs bucket
/// accepts. Cancelling is a normal outcome and returns null, not an error.
class DocumentPicker {
  const DocumentPicker();

  static const List<String> allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png', 'webp'];

  /// The bucket's own limit, so an oversized file is refused before the upload.
  static const int maxBytes = 10 * 1024 * 1024;

  Future<PickedDocument?> pick() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null; // cancelled
    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null) return null;
    return PickedDocument(
      name: file.name,
      extension: (file.extension ?? 'bin').toLowerCase(),
      bytes: bytes,
    );
  }
}
