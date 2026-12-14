import '../entities/chat_message.dart';

abstract interface class ChatRepository {
  /// The conversation between the signed-in client and his coach, oldest first.
  Future<List<ChatMessage>> conversation();

  /// Live updates for the same thread: the whole list again whenever a row
  /// changes. The screen reads once on open as well, so a dropped socket costs
  /// freshness, not the conversation.
  Stream<List<ChatMessage>> watch();

  /// Sends a message as the signed-in user. The row is what proves it was sent;
  /// the screen only clears the field after the insert returns.
  Future<void> send(String body);
}
