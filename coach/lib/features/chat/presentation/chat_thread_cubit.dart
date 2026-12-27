import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/chat_repository.dart';
import '../domain/chat_message.dart';
import 'pending_message.dart';
import '../../../core/observability/app_log.dart';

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
    this.hasMore = true,
    this.loadingOlder = false,
  });

  final List<ChatMessage> messages;
  final List<PendingMessage> pending;
  final bool busy;

  /// What went wrong on the last read or write, kept so the screen can say it.
  final Object? failure;
  final bool live;
  final DateTime? loadedAt;

  /// True while the server may still hold messages older than the first one on
  /// screen. The thread starts assuming it does, and stops once a page comes
  /// back short.
  final bool hasMore;

  /// True while an older page is being fetched, so a scroll gesture cannot ask
  /// twice for the same page.
  final bool loadingOlder;

  bool get hasFailed => failure != null;

  ChatThreadState copyWith({
    List<ChatMessage>? messages,
    List<PendingMessage>? pending,
    bool? busy,
    Object? failure,
    bool clearFailure = false,
    bool? live,
    DateTime? loadedAt,
    bool? hasMore,
    bool? loadingOlder,
  }) =>
      ChatThreadState(
        messages: messages ?? this.messages,
        pending: pending ?? this.pending,
        busy: busy ?? this.busy,
        failure: clearFailure ? null : (failure ?? this.failure),
        live: live ?? this.live,
        loadedAt: loadedAt ?? this.loadedAt,
        hasMore: hasMore ?? this.hasMore,
        loadingOlder: loadingOlder ?? this.loadingOlder,
      );

  @override
  List<Object?> get props => [messages, pending, busy, failure, live, loadedAt, hasMore, loadingOlder];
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
    final result = await _repo.loadThread(clientId);
    final messages = result.fold<List<ChatMessage>?>(
      (failure) => null,
      (messages) => messages,
    );
    if (messages == null) {
      emit(state.copyWith(busy: false, failure: result.fold((f) => f, (_) => null)));
      return;
    }
    emit(state.copyWith(
      messages: messages,
      busy: false,
      loadedAt: _clock(),
      // A page shorter than the page size is the beginning of the thread.
      hasMore: messages.length >= _pageSize,
      clearFailure: true,
    ));
    await _repo.markRead(clientId);
    // Anything that failed to send while the connection was down is still
    // here. Opening the thread again is the retry: the person does not have to
    // find the red row and tap it, and the message is not lost with the screen.
    for (final failed in state.pending.where((message) => message.failed).toList()) {
      await retry(failed);
    }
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

  /// The page size every read asks for. Kept here so "short page" means the
  /// same thing in both places it is decided.
  static const int _pageSize = 100;

  /// Reads the page before the oldest message on screen.
  ///
  /// Called when the thread is scrolled to its top; it does nothing while a page
  /// is already on its way, when there is nothing older, or when the thread is
  /// empty.
  Future<void> loadOlder() async {
    if (state.loadingOlder || !state.hasMore || state.messages.isEmpty) return;
    emit(state.copyWith(loadingOlder: true));
    final oldest = state.messages.first.sentAt;
    final result = await _repo.loadThread(clientId, before: oldest);
    final page = result.getOrElse((_) => const <ChatMessage>[]);
    if (result.isLeft()) {
      // The page did not arrive: leave the thread as it is and let the next
      // scroll ask again, rather than showing a thread with a hole in it.
      emit(state.copyWith(loadingOlder: false));
      return;
    }
    final known = {for (final message in state.messages) message.id};
    final older = [for (final message in page) if (!known.contains(message.id)) message];
    emit(state.copyWith(
      messages: [...older, ...state.messages],
      loadingOlder: false,
      hasMore: page.length >= _pageSize,
    ));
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
      // A file that already reached the server keeps its address: a retry
      // sends the message, not a second copy of the picture.
      String? url = local.uploadedUrl;
      final bytes = local.localBytes;
      if (url == null && bytes != null) {
        final uploaded = local.attachmentType == 'image'
            ? await _repo.uploadChatPhoto(bytes: bytes, extension: local.extension ?? 'jpg')
            : await _repo.uploadVoice(bytes: bytes, extension: local.extension ?? 'm4a');
        if (uploaded.isLeft()) {
          _replace(local.localId, local.copyWith(failed: true));
          return;
        }
        url = uploaded.getOrElse((_) => '');
        if (url.isNotEmpty) _replace(local.localId, local.copyWith(uploadedUrl: url));
      }
      final sent = await _repo.send(
        clientId: clientId,
        body: local.body,
        attachmentUrl: url,
        attachmentType: local.attachmentType,
        attachmentDurationSeconds: local.seconds,
      );
      if (sent.isLeft()) {
        _replace(local.localId, local.copyWith(failed: true));
        return;
      }
      final reloaded = await _repo.loadThread(clientId);
      emit(state.copyWith(
        messages: reloaded.getOrElse((_) => state.messages),
        pending: state.pending.where((p) => p.localId != local.localId).toList(),
        loadedAt: _clock(),
      ));
    } catch (error, stack) {
      AppLog.warn('chat_thread_cubit', error, stack);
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
      final deleted =
          await _repo.deleteMessage(clientId, message.id, forEveryone: forEveryone);
      if (deleted.isLeft()) {
        emit(state.copyWith(failure: deleted.fold((f) => f, (_) => null)));
        return;
      }
      final reloaded = await _repo.loadThread(clientId);
      emit(state.copyWith(
        messages: reloaded.getOrElse((_) => state.messages),
        clearFailure: true,
      ));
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
