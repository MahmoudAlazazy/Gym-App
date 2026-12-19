import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/chat_repository.dart';
import '../domain/chat_message.dart';
import 'chat_controllers.dart';

/// Everything the thread shows: what the server has, what is still on its way,
/// and which of the two the screen is reading from.
class ChatThreadState extends Equatable {
  const ChatThreadState({
    this.messages = const [],
    this.pending = const [],
    this.busy = false,
    this.failure,
    this.live = false,
    this.loadedAt,
  });

  final List<ChatMessage> messages;
  final List<PendingMessage> pending;
  final bool busy;

  /// What went wrong on the last read or write, kept so the screen can say it.
  final Object? failure;
  final bool live;
  final DateTime? loadedAt;

  bool get hasFailed => failure != null;

  ChatThreadState copyWith({
    List<ChatMessage>? messages,
    List<PendingMessage>? pending,
    bool? busy,
    Object? failure,
    bool clearFailure = false,
    bool? live,
    DateTime? loadedAt,
  }) =>
      ChatThreadState(
        messages: messages ?? this.messages,
        pending: pending ?? this.pending,
        busy: busy ?? this.busy,
        failure: clearFailure ? null : (failure ?? this.failure),
        live: live ?? this.live,
        loadedAt: loadedAt ?? this.loadedAt,
      );

  @override
  List<Object?> get props => [messages, pending, busy, failure, live, loadedAt];
}

/// One thread with one client, as a bloc.
///
/// The read on open is the fallback for a socket that never connects or drops
/// later. [ChatThreadState.live] says which of the two is feeding the screen,
/// and the screen only says it is not live when it actually is not.
class ChatThreadCubit extends Cubit<ChatThreadState> {
  ChatThreadCubit(
    this._repo, {
    required this.clientId,
    required this.clientName,
    DateTime Function()? clock,
  })  : _clock = clock ?? DateTime.now,
        super(const ChatThreadState());

  final ChatRepository _repo;
  final String clientId;
  final String clientName;
  final DateTime Function() _clock;

  StreamSubscription<List<ChatMessage>>? _subscription;
  int _pendingCounter = 0;

  Future<void> load() async {
    emit(state.copyWith(busy: true, clearFailure: true));
    try {
      final messages = await _repo.loadThread(clientId);
      emit(state.copyWith(
        messages: messages,
        busy: false,
        loadedAt: _clock(),
        clearFailure: true,
      ));
    } catch (error) {
      emit(state.copyWith(busy: false, failure: error));
      return;
    }
    await _repo.markRead(clientId);
    _subscribe();
  }

  void _subscribe() {
    _subscription?.cancel();
    _subscription = _repo.watchThread(clientId).listen(
      (messages) => emit(state.copyWith(messages: messages, live: true, loadedAt: _clock())),
      onError: (Object _) => emit(state.copyWith(live: false)),
      onDone: () => emit(state.copyWith(live: false)),
      cancelOnError: false,
    );
  }

  String _nextLocalId() => 'local-${_clock().microsecondsSinceEpoch}-${_pendingCounter++}';

  Future<void> queueText(String body) async {
    final text = body.trim();
    if (text.isEmpty) return;
    final local = PendingMessage(localId: _nextLocalId(), body: text);
    emit(state.copyWith(pending: [...state.pending, local]));
    await _deliver(local);
  }

  Future<void> queuePhoto(List<int> bytes, String extension) async {
    final local = PendingMessage(
      localId: _nextLocalId(),
      body: '',
      attachmentType: 'image',
      extension: extension,
      localBytes: bytes,
    );
    emit(state.copyWith(pending: [...state.pending, local]));
    await _deliver(local);
  }

  Future<void> queueVoice(List<int> bytes, String extension, {int? seconds}) async {
    final local = PendingMessage(
      localId: _nextLocalId(),
      body: '',
      attachmentType: 'audio',
      extension: extension,
      seconds: seconds,
      localBytes: bytes,
    );
    emit(state.copyWith(pending: [...state.pending, local]));
    await _deliver(local);
  }

  /// Sends a row that failed before, in place, keeping its position.
  Future<void> retry(PendingMessage local) async {
    if (!local.failed) return;
    _replace(local.localId, local.copyWith(failed: false));
    await _deliver(state.pending.firstWhere((p) => p.localId == local.localId));
  }

  Future<void> _deliver(PendingMessage local) async {
    try {
      String? url;
      final bytes = local.localBytes;
      if (bytes != null) {
        url = local.attachmentType == 'image'
            ? await _repo.uploadChatPhoto(bytes: bytes, extension: local.extension ?? 'jpg')
            : await _repo.uploadVoice(bytes: bytes, extension: local.extension ?? 'm4a');
      }
      await _repo.send(
        clientId: clientId,
        body: local.body,
        attachmentUrl: url,
        attachmentType: local.attachmentType,
        attachmentDurationSeconds: local.seconds,
      );
      final messages = await _repo.loadThread(clientId);
      emit(state.copyWith(
        messages: messages,
        pending: state.pending.where((p) => p.localId != local.localId).toList(),
        loadedAt: _clock(),
      ));
    } catch (_) {
      _replace(local.localId, local.copyWith(failed: true));
    }
  }

  void _replace(String localId, PendingMessage next) {
    emit(state.copyWith(pending: [
      for (final p in state.pending) if (p.localId == localId) next else p,
    ]));
  }

  /// Takes a message back from both sides, or hides it from this one.
  Future<void> deleteMessage(ChatMessage message, {required bool forEveryone}) async {
    try {
      await _repo.deleteMessage(clientId, message.id, forEveryone: forEveryone);
      final messages = await _repo.loadThread(clientId);
      emit(state.copyWith(messages: messages, clearFailure: true));
    } catch (error) {
      emit(state.copyWith(failure: error));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
