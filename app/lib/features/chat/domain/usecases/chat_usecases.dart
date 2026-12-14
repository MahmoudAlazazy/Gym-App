import '../entities/chat_message.dart';
import '../repositories/chat_repository.dart';

class LoadConversation {
  const LoadConversation(this._repository);

  final ChatRepository _repository;

  Future<List<ChatMessage>> call() => _repository.conversation();
}

class WatchConversation {
  const WatchConversation(this._repository);

  final ChatRepository _repository;

  Stream<List<ChatMessage>> call() => _repository.watch();
}

class SendChatMessage {
  const SendChatMessage(this._repository);

  final ChatRepository _repository;

  Future<void> call(String body) => _repository.send(body);
}
