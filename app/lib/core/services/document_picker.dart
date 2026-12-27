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
/// Uses file_picker 13's list-returning API. The selected platform file exposes
/// its bytes directly for upload.
class DocumentPicker {
  const DocumentPicker();

  /// A phone photo of the transfer receipt is the primary case; a PDF is
  /// accepted because some banks send one.
  static const List<String> allowedExtensions = ['jpg', 'jpeg', 'png', 'pdf'];

  /// The bucket's own limit, so an oversized file is refused before the upload.
  static const int maxBytes = 10 * 1024 * 1024;

  /// A form-check clip: what a phone records, not a document.
  static const List<String> videoExtensions = ['mp4', 'mov', 'm4v'];

  /// What the API takes for a clip, less a margin for the multipart wrapper.
  /// The clip is shrunk to 720p before this is measured, so a phone's ordinary
  /// two-minute recording lands far under it; the cap is the backstop for a
  /// file the compressor could not touch.
  static const int maxVideoBytes = 60 * 1024 * 1024;

  Future<PickedDocument?> pickVideo() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: videoExtensions,
    );
    if (files.isEmpty) return null;
    final file = files.first;
    final bytes = await file.readAsBytes();
    return PickedDocument(
      name: file.name,
      extension: (file.extension ?? 'mp4').toLowerCase(),
      bytes: bytes,
    );
  }

  Future<PickedDocument?> pick() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
    );
    if (files.isEmpty) return null; // cancelled
    final file = files.first;
    final bytes = await file.readAsBytes();
    return PickedDocument(
      name: file.name,
      extension: (file.extension ?? 'bin').toLowerCase(),
      bytes: bytes,
    );
  }
}
