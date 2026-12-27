import 'package:fpdart/fpdart.dart';

import '../domain/chat_failure.dart';
import '../domain/chat_message.dart';

/// The coach's threads, one per client, from `chat_messages`.
///
/// The read on open is the fallback; the realtime stream is what makes the
/// thread live. A socket that drops leaves the conversation on screen and the
/// screen says it is not live instead of pretending.
abstract class ChatRepository {
  Future<Either<ChatFailure, List<Conversation>>> loadConversations();

  /// One page of a thread, newest last.
  ///
  /// [before] asks for the messages older than that instant: the first page is
  /// the newest hundred, and scrolling up asks for the hundred before it, so a
  /// long conversation is never downloaded in full to show the last line.
  Future<Either<ChatFailure, List<ChatMessage>>> loadThread(
    String clientId, {
    DateTime? before,
    int limit,
  });

  Stream<List<ChatMessage>> watchThread(String clientId);

  Future<Either<ChatFailure, Unit>> send({
    required String clientId,
    required String body,
    String? attachmentUrl,
    String? attachmentType,
    int? attachmentDurationSeconds,
  });

  /// Stores one picture and returns the URL the API serves it from. The thread
  /// sends that URL with the message, so the file and the words arrive as one
  /// row instead of two steps that can disagree.
  Future<Either<ChatFailure, String>> uploadChatPhoto({required List<int> bytes, required String extension});

  /// The same for a recorded note: the phone records AAC in an MP4 container,
  /// which the API stores as audio/mp4.
  Future<Either<ChatFailure, String>> uploadVoice({required List<int> bytes, required String extension});

  /// Takes a message back from both sides, or hides it from this one.
  Future<Either<ChatFailure, Unit>> deleteMessage(String clientId, String messageId, {required bool forEveryone});

  /// Marks the client's messages in this thread as read by the coach.
  Future<Either<ChatFailure, Unit>> markRead(String clientId);
}
