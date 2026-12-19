/// One message in a coach/client thread.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.body,
    required this.sentAt,
    required this.fromMe,
    this.readAt,
    this.attachmentUrl,
    this.attachmentType,
    this.durationSeconds,
    this.deletedAt,
  });

  final String id;
  final String body;
  final DateTime sentAt;
  final bool fromMe;

  /// When the other side read it. Null until they do, and the bubble says
  /// nothing rather than claiming a read that has not happened.
  final DateTime? readAt;

  /// The file sent with the message, when it carried one. The API stores the
  /// file's own address and whether it is a picture or a clip; a message with
  /// neither is words only.
  final String? attachmentUrl;
  final String? attachmentType;

  /// The length the recorder measured when it stopped. Null on a message that
  /// carried no clip, and on one sent before the length was stored; the bubble
  /// then asks the player instead.
  final int? durationSeconds;

  /// When the message was taken back from both sides. The words and the file are
  /// gone; the row stays so the thread can say a message was deleted there.
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  bool get isImage => attachmentType == 'image' && (attachmentUrl?.isNotEmpty ?? false);

  bool get isVideo => attachmentType == 'video' && (attachmentUrl?.isNotEmpty ?? false);

  bool get isAudio => attachmentType == 'audio' && (attachmentUrl?.isNotEmpty ?? false);

  bool get read => readAt != null;
}

/// A thread as it appears in the coach's inbox.
class Conversation {
  const Conversation({
    required this.clientId,
    required this.name,
    this.avatarUrl,
    this.lastBody,
    this.lastAt,
    this.unread = 0,
    this.mineLast = false,
  });

  final String clientId;
  final String name;
  final String? avatarUrl;
  final String? lastBody;
  final DateTime? lastAt;
  final int unread;

  /// True when the last word was the coach's, so the row can mark it as sent by
  /// him instead of looking like an unanswered message.
  final bool mineLast;
}
