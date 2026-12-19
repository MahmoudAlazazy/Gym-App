import '../../domain/entities/chat_attachment.dart';
import '../../domain/entities/chat_message.dart';

/// The seam the chat screen talks to.
///
/// Two implementations answer it: the Supabase one the app grew up on, and the
/// API one that serves the thread now. The repository above never learns which
/// is behind it, so no screen can end up reading two authorities at once.
abstract interface class ChatSource {
  Future<List<ChatMessage>> conversation();

  Stream<List<ChatMessage>> watch();

  Future<void> send(String body, {String? clientToken});

  Future<void> sendAttachment(
    ChatAttachment attachment, {
    String? clientToken,
    void Function(double progress)? onProgress,
  });

  /// Takes a message back from both sides, or hides it from this one.
  Future<void> deleteMessage(String messageId, {required bool forEveryone});

  Stream<bool> peerTyping();

  Future<void> setTyping(bool typing);
}
