import 'dart:typed_data';

/// A file the user chose, before it has reached the bucket.
///
/// The bytes travel with it because the bubble shows what was picked, and
/// because the upload is one call: pick, upload, then the row that points at it.
class ChatAttachment {
  const ChatAttachment({
    required this.name,
    required this.bytes,
    required this.mime,
    required this.type,
  });

  final String name;
  final Uint8List bytes;
  final String mime;

  /// One of `image`, `video`, `file`: the three the table accepts.
  final String type;

  bool get isImage => type == 'image';
}
