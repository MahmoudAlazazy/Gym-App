import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/chat_repository.dart';
import '../domain/chat_message.dart';

/// The inbox as a bloc: one row per client with the last word and the unread
/// count.
class ConversationsState extends Equatable {
  const ConversationsState({
    this.conversations = const [],
    this.busy = false,
    this.failure,
  });

  final List<Conversation> conversations;
  final bool busy;
  final Object? failure;

  int get unreadTotal => conversations.fold(0, (sum, c) => sum + c.unread);

  @override
  List<Object?> get props => [conversations, busy, failure];
}

class ConversationsCubit extends Cubit<ConversationsState> {
  ConversationsCubit(this._repo) : super(const ConversationsState());

  final ChatRepository _repo;

  Future<void> load() async {
    emit(ConversationsState(conversations: state.conversations, busy: true));
    try {
      final result = await _repo.loadConversations();
      final conversations = result.getOrElse((_) => state.conversations);
      emit(ConversationsState(
        conversations: conversations,
        failure: result.fold((f) => f, (_) => null),
      ));
    } catch (error) {
      emit(ConversationsState(conversations: state.conversations, failure: error));
    }
  }
}
