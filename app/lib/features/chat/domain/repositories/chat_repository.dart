import '../entities/chat_message.dart';

abstract interface class ChatRepository {
  /// The conversation between the signed-in client and his coach, oldest first.
  Future<List<ChatMessage>> conversation();

  /// Sends a message as the signed-in user. The row is what proves it was sent;
  /// the screen only clears the field after the insert returns.
  Future<void> send(String body);
}
