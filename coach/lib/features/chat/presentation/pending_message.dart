

/// A message on its way: what the coach sent, drawn at once and held on screen
/// until the server has it. It carries the file itself when it has one, so the
/// picture is on screen before the upload has finished.
class PendingMessage {
  const PendingMessage({
    required this.localId,
    required this.body,
    this.attachmentType,
    this.extension,
    this.seconds,
    this.localBytes,
    this.failed = false,
  });

  final String localId;
  final String body;
  final String? attachmentType;
  final String? extension;
  final int? seconds;
  final List<int>? localBytes;
  final bool failed;

  bool get isImage => attachmentType == 'image' && localBytes != null;
  bool get isAudio => attachmentType == 'audio';
  bool get isVideo => attachmentType == 'video';

  PendingMessage copyWith({bool? failed}) => PendingMessage(
        localId: localId,
        body: body,
        attachmentType: attachmentType,
        extension: extension,
        seconds: seconds,
        localBytes: localBytes,
        failed: failed ?? this.failed,
      );
}
