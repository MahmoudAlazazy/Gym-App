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

/// What the screen shows once a document is stored: the bucket path, the name
/// the applicant recognises, and the bytes it came from, so the receipt can be
/// previewed without a second download.
class StoredDocument {
  const StoredDocument({
    required this.path,
    required this.name,
    this.bytes,
    this.extension,
  });

  final String path;
  final String name;
  final Uint8List? bytes;
  final String? extension;

  /// True when the file can be drawn as an image. A PDF is a receipt too, but
  /// it gets an icon rather than a thumbnail.
  bool get isImage {
    final ext = (extension ?? name.split('.').last).toLowerCase();
    return ext == 'jpg' || ext == 'jpeg' || ext == 'png' || ext == 'webp';
  }
}

/// Opens the platform file picker for the document types the coach-docs bucket
/// accepts. Cancelling is a normal outcome and returns null, not an error.
///
/// Written against file_picker 11.0.3, pinned in pubspec.yaml: that version's
/// `FilePicker.pickFiles` is a static returning `FilePickerResult?` and takes
/// `withData`. Do not relax the pin without changing these two calls with it.
class DocumentPicker {
  const DocumentPicker();

  /// A phone photo of the transfer receipt is the primary case; a PDF is
  /// accepted because some banks send one.
  static const List<String> allowedExtensions = ['jpg', 'jpeg', 'png', 'pdf'];

  /// The bucket's own limit, so an oversized file is refused before the upload.
  static const int maxBytes = 10 * 1024 * 1024;

  /// A form-check clip: what a phone records, not a document.
  static const List<String> videoExtensions = ['mp4', 'mov', 'm4v'];

  /// The clips bucket's own limit.
  /// The API takes videos up to 25 MB. A clip bigger than that is refused
  /// there, so the phone says so before it reads a single byte.
  static const int maxVideoBytes = 10 * 1024 * 1024;

  Future<PickedDocument?> pickVideo() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: videoExtensions,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null) return null;
    return PickedDocument(
      name: file.name,
      extension: (file.extension ?? 'mp4').toLowerCase(),
      bytes: bytes,
    );
  }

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
