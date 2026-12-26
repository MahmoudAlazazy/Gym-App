import 'package:flutter_bloc/flutter_bloc.dart';

/// What the coach typed into the search box on his conversations.
class ConversationsFilterState {
  const ConversationsFilterState({this.query = ''});

  final String query;

  /// The query as it is matched: trimmed, lower case.
  String get needle => query.trim().toLowerCase();

  ConversationsFilterState copyWith({String? query}) =>
      ConversationsFilterState(query: query ?? this.query);
}

class ConversationsFilterCubit extends Cubit<ConversationsFilterState> {
  ConversationsFilterCubit() : super(const ConversationsFilterState());

  void search(String query) => emit(state.copyWith(query: query));
}
