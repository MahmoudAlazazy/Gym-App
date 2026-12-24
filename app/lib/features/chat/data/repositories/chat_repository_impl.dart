import 'package:fpdart/fpdart.dart';

import '../../domain/entities/chat_attachment.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_source.dart';
import '../../../../core/error/app_failure.dart';

/// The repository adds nothing the source does not: the source already turns
/// every failure into a [AppFailure], so this is a straight pass-through that
/// keeps the domain free of the transport.
class ChatRepositoryImpl implements ChatRepository {
  const ChatRepositoryImpl(this._remote);

  final ChatSource _remote;

  @override
  Future<Either<AppFailure, List<ChatMessage>>> conversation() =>
      _remote.conversation();

  @override
  Future<Either<AppFailure, List<ChatMessage>>> olderThan(DateTime before,
          {int limit = 50}) =>
      _remote.olderThan(before, limit: limit);

  @override
  Stream<List<ChatMessage>> watch() => _remote.watch();

  @override
  Future<Either<AppFailure, Unit>> send(String body, {String? clientToken}) =>
      _remote.send(body, clientToken: clientToken);

  @override
  Future<Either<AppFailure, Unit>> sendAttachment(ChatAttachment attachment,
          {String? clientToken,
          void Function(double progress)? onProgress}) =>
      _remote.sendAttachment(attachment,
          clientToken: clientToken, onProgress: onProgress);

  @override
  Future<Either<AppFailure, Unit>> deleteMessage(String messageId,
          {required bool forEveryone}) =>
      _remote.deleteMessage(messageId, forEveryone: forEveryone);

  @override
  Stream<bool> peerTyping() => _remote.peerTyping();

  @override
  Future<Either<AppFailure, Unit>> setTyping(bool typing) =>
      _remote.setTyping(typing);
}
