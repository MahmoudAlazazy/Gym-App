import 'package:fpdart/fpdart.dart';

import '../chat_failure.dart';
import '../entities/chat_attachment.dart';
import '../entities/chat_message.dart';
import '../repositories/chat_repository.dart';

class LoadConversation {
  const LoadConversation(this._repository);

  final ChatRepository _repository;

  Future<Either<ChatFailure, List<ChatMessage>>> call() =>
      _repository.conversation();
}

class WatchConversation {
  const WatchConversation(this._repository);

  final ChatRepository _repository;

  Stream<List<ChatMessage>> call() => _repository.watch();
}

class SendChatMessage {
  const SendChatMessage(this._repository);

  final ChatRepository _repository;

  Future<Either<ChatFailure, Unit>> call(String body, {String? clientToken}) =>
      _repository.send(body, clientToken: clientToken);
}

class SendChatAttachment {
  const SendChatAttachment(this._repository);

  final ChatRepository _repository;

  Future<Either<ChatFailure, Unit>> call(
    ChatAttachment attachment, {
    String? clientToken,
    void Function(double progress)? onProgress,
  }) =>
      _repository.sendAttachment(attachment,
          clientToken: clientToken, onProgress: onProgress);
}

class DeleteChatMessage {
  const DeleteChatMessage(this._repository);

  final ChatRepository _repository;

  Future<Either<ChatFailure, Unit>> call(String messageId,
          {required bool forEveryone}) =>
      _repository.deleteMessage(messageId, forEveryone: forEveryone);
}

class WatchPeerTyping {
  const WatchPeerTyping(this._repository);

  final ChatRepository _repository;

  Stream<bool> call() => _repository.peerTyping();
}

class SetChatTyping {
  const SetChatTyping(this._repository);

  final ChatRepository _repository;

  Future<Either<ChatFailure, Unit>> call(bool typing) =>
      _repository.setTyping(typing);
}
