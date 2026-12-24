import 'package:fpdart/fpdart.dart';

import '../../domain/entities/chat_attachment.dart';
import '../../domain/entities/chat_message.dart';
import '../../../../core/error/app_failure.dart';

/// The seam the chat screen talks to.
///
/// Two implementations answer it: the Supabase one the app grew up on, and the
/// API one that serves the thread now. The repository above never learns which
/// is behind it, so no screen can end up reading two authorities at once.
abstract interface class ChatSource {
  Future<Either<AppFailure, List<ChatMessage>>> conversation();

  /// The page before [before]: the API takes a timestamp and a limit, so the
  /// thread can be read backwards instead of stopping at the first hundred
  /// messages.
  Future<Either<AppFailure, List<ChatMessage>>> olderThan(DateTime before,
      {int limit});

  Stream<List<ChatMessage>> watch();

  Future<Either<AppFailure, Unit>> send(String body, {String? clientToken});

  Future<Either<AppFailure, Unit>> sendAttachment(
    ChatAttachment attachment, {
    String? clientToken,
    void Function(double progress)? onProgress,
  });

  /// Takes a message back from both sides, or hides it from this one.
  Future<Either<AppFailure, Unit>> deleteMessage(String messageId, {required bool forEveryone});

  Stream<bool> peerTyping();

  Future<Either<AppFailure, Unit>> setTyping(bool typing);
}
