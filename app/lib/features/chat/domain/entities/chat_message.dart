import 'dart:typed_data';

/// One message between a client and his coach, as the app shows it.
///
/// The two timestamps are what the sender's ticks read from: sent means the row
/// exists, delivered means the other phone has it, read means he opened it.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.body,
    required this.sentAt,
    required this.fromMe,
    this.deliveredAt,
    this.readAt,
    this.clientToken,
    this.failed = false,
    this.attachmentPath,
    this.attachmentType,
    this.attachmentName,
    this.attachmentBytes,
    this.attachmentDurationS,
    this.mediaUrl,
    this.localBytes,
    this.deletedAt,
  });

  final String id;
  final String body;
  final DateTime sentAt;
  final bool fromMe;
  final DateTime? deliveredAt;
  final DateTime? readAt;

  /// Set on a message the app queued before it reached the server, so a retry
  /// of the same message is the same row and not a second one.
  final String? clientToken;

  /// A queued message whose send failed: it stays on screen with a retry, it is
  /// not shown as sent.
  final bool failed;

  /// The file in the `chat-media` bucket, when the message carries one.
  final String? attachmentPath;

  /// `image`, `video` or `file`.
  final String? attachmentType;

  /// The name the sender recognises, kept so the bubble can say what was sent.
  final String? attachmentName;

  final int? attachmentBytes;

  /// The length of a recorded note, as the sender's phone measured it.
  final int? attachmentDurationS;

  /// A short-lived signed link to [attachmentPath], filled in when the thread
  /// is read. Null means the file could not be linked, not that it is absent.
  final String? mediaUrl;

  /// The file itself, on a message that has not reached the server yet. It is
  /// what the bubble draws so a picture is on screen before the upload ends.
  final Uint8List? localBytes;

  /// When the message was taken back from both sides. The words and the file
  /// are gone; the row stays so both threads can say a message was deleted.
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  bool get hasAttachment => attachmentPath != null;
  bool get isImage => attachmentType == 'image';
  bool get isVideo => attachmentType == 'video';
  bool get isAudio => attachmentType == 'audio';

  ChatMessage copyWith({
    String? id,
    DateTime? deliveredAt,
    DateTime? readAt,
    bool? failed,
    String? mediaUrl,
  }) =>
      ChatMessage(
        id: id ?? this.id,
        body: body,
        sentAt: sentAt,
        fromMe: fromMe,
        deliveredAt: deliveredAt ?? this.deliveredAt,
        readAt: readAt ?? this.readAt,
        clientToken: clientToken,
        failed: failed ?? this.failed,
        attachmentPath: attachmentPath,
        attachmentType: attachmentType,
        attachmentName: attachmentName,
        attachmentBytes: attachmentBytes,
        attachmentDurationS: attachmentDurationS,
        mediaUrl: mediaUrl ?? this.mediaUrl,
        localBytes: localBytes,
        deletedAt: deletedAt,
      );

  /// What the tick on the sender's bubble should show.
  MessageReceipt get receipt {
    if (failed) return MessageReceipt.failed;
    if (readAt != null) return MessageReceipt.read;
    if (deliveredAt != null) return MessageReceipt.delivered;
    return MessageReceipt.sent;
  }
}

enum MessageReceipt { sent, delivered, read, failed }
