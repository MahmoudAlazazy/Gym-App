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
    this.seconds,
  });

  final String name;
  final Uint8List bytes;
  final String mime;

  /// One of `image`, `video`, `audio`: the three the table accepts.
  final String type;

  /// How long a recorded note runs, measured by the recorder that made it. The
  /// row carries it so the bubble can show a length before the player has read
  /// the file. Null for a file that has no length.
  final int? seconds;

  bool get isImage => type == 'image';
  bool get isAudio => type == 'audio';
}
