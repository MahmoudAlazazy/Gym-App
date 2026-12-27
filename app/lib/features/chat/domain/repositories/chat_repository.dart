import 'package:fpdart/fpdart.dart';

import '../entities/chat_attachment.dart';
import '../entities/chat_message.dart';
import '../../../../core/error/app_failure.dart';

abstract interface class ChatRepository {
  /// The conversation between the signed-in client and his coach, oldest first.
  Future<Either<AppFailure, List<ChatMessage>>> conversation();

  /// The messages before [before], oldest first. The thread is read backwards a
  /// page at a time, so scrolling up reaches the first message ever sent rather
  /// than stopping at the newest hundred.
  Future<Either<AppFailure, List<ChatMessage>>> olderThan(DateTime before,
      {int limit});

  /// Live updates for the same thread: the whole list again whenever a row
  /// changes. The screen reads once on open as well, so a dropped socket costs
  /// freshness, not the conversation.
  Stream<List<ChatMessage>> watch();

  /// Sends a message as the signed-in user. The row is what proves it was sent;
  /// the screen only clears the field after the insert returns.
  ///
  /// [clientToken] makes a retry of the same message the same row: the unique
  /// index on (sender, token) rejects the duplicate instead of posting it twice.
  Future<Either<AppFailure, Unit>> send(String body, {String? clientToken});

  /// Uploads a file to the conversation's bucket and posts the row that points
  /// at it. The row is what the other side reads, so a failed insert takes the
  /// uploaded file back out of the bucket.
  Future<Either<AppFailure, Unit>> sendAttachment(
    ChatAttachment attachment, {
    String? clientToken,
    void Function(double progress)? onProgress,
  });

  /// Takes a message back from both sides, or hides it from this one.
  Future<Either<AppFailure, Unit>> deleteMessage(String messageId,
      {required bool forEveryone});

  /// True while the other person in the thread has the screen open and is
  /// typing. Presence, not a row: it lives only while a screen is open.
  Stream<bool> peerTyping();

  /// Tells the other side whether this user is typing.
  Future<Either<AppFailure, Unit>> setTyping(bool typing);
}
