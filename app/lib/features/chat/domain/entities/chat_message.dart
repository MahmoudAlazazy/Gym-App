/// One message between a client and his coach, as the app shows it.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.body,
    required this.sentAt,
    required this.fromMe,
  });

  final String id;
  final String body;
  final DateTime sentAt;
  final bool fromMe;
}
