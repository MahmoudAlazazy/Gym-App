import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

import '../domain/entities/chat_attachment.dart';
import '../domain/entities/chat_message.dart';
import '../domain/usecases/chat_usecases.dart';
import '../../../core/error/app_failure.dart';

/// The thread's state, live while the screen is open.
///
/// The read on open still happens: it is the fallback for a socket that never
/// connects or drops later, so the screen always has the conversation even when
/// realtime is down. [live] says which of the two is currently feeding it, and
/// the screen only apologises for being stale when it actually is.
class ChatThreadState {
  const ChatThreadState({
    this.messages = const <ChatMessage>[],
    this.live = false,
    this.peerTyping = false,
    this.queued = 0,
    this.uploading = false,
    this.busy = false,
    this.failure,
    this.isDemo = false,
    this.canSendFiles = false,
    this.uploadProgress = const <String, double>{},
  });

  final List<ChatMessage> messages;

  /// True while realtime is feeding the list.
  final bool live;

  /// True while the other person is typing, from presence on the thread.
  final bool peerTyping;

  /// How many messages are waiting for the network.
  final int queued;

  /// True while a file is on its way to the bucket.
  final bool uploading;

  /// True while an async action the screen started is still running.
  final bool busy;

  /// The last failure, cleared by the next action.
  final AppFailure? failure;

  /// True when the screen runs without a server: nothing leaves the phone.
  final bool isDemo;

  /// True when the screen can send a file: the bucket path needs a backend.
  final bool canSendFiles;

  /// How much of each file has gone up, by the token its message carries.
  final Map<String, double> uploadProgress;

  /// The share of a file that has been uploaded, for the bubble's own bar.
  /// Null when the message carries no file.
  double? progressFor(String? token) =>
      token == null ? null : uploadProgress[token];
}

/// The chat feature's state holder: one per open thread.
///
/// Every call answers through a [AppFailure] value rather than a throw, so the
/// screen always has something to show, and the bubble on screen is always the
/// message the server has.
class ChatThreadCubit extends Cubit<ChatThreadState> {
  ChatThreadCubit({
    LoadConversation? load,
    LoadOlderMessages? loadOlder,
    SendChatMessage? send,
    WatchConversation? watch,
    SendChatAttachment? sendAttachment,
    DeleteChatMessage? delete,
    WatchPeerTyping? watchTyping,
    SetChatTyping? setTyping,
  })  : _load = load,
        _loadOlder = loadOlder,
        _send = send,
        _watch = watch,
        _sendAttachment = sendAttachment,
        _delete = delete,
        _watchTyping = watchTyping,
        _setTyping = setTyping,
        super(ChatThreadState(
          isDemo: load == null || send == null,
          canSendFiles: sendAttachment != null,
        ));

  final LoadConversation? _load;
  final LoadOlderMessages? _loadOlder;
  final SendChatMessage? _send;
  final WatchConversation? _watch;
  final SendChatAttachment? _sendAttachment;
  final DeleteChatMessage? _delete;
  final WatchPeerTyping? _watchTyping;
  final SetChatTyping? _setTyping;

  List<ChatMessage> _messages = const <ChatMessage>[];

  /// Messages typed while the network was away. They are shown, marked as not
  /// sent, and flushed in order when a send succeeds again.
  final List<ChatMessage> _queue = <ChatMessage>[];
  bool _flushing = false;
  StreamSubscription<List<ChatMessage>>? _subscription;
  StreamSubscription<bool>? _typingSubscription;
  bool _live = false;
  bool _peerTyping = false;
  bool _busy = false;
  AppFailure? _failure;

  /// Files waiting for the network, by the token their message carries.
  final Map<String, ChatAttachment> _pendingAttachments =
      <String, ChatAttachment>{};

  /// How much of each file has gone up, by the same token.
  final Map<String, double> _uploadProgress = <String, double>{};

  /// Files in flight right now. A file that failed and is waiting for the retry
  /// is queued, not uploading: the attach button must come back so the next
  /// file can be picked.
  int _uploadsInFlight = 0;

  bool _typingSent = false;
  Timer? _typingOff;

  void _emit() {
    emit(ChatThreadState(
      messages: List<ChatMessage>.unmodifiable(_messages),
      live: _live,
      peerTyping: _peerTyping,
      queued: _queue.length,
      uploading: _uploadsInFlight > 0,
      busy: _busy,
      failure: _failure,
      isDemo: _load == null || _send == null,
      canSendFiles: _sendAttachment != null,
      uploadProgress: Map<String, double>.unmodifiable(_uploadProgress),
    ));
  }

  /// Runs one action with [ChatThreadState.busy] set, recording whatever
  /// failure it answers with. The screen decides how to show it.
  Future<bool> _run(Future<AppFailure?> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _failure = null;
    _emit();
    AppFailure? failure;
    try {
      failure = await action();
    } catch (error) {
      failure = AppFailure.from(error);
    }
    _busy = false;
    _failure = failure;
    _emit();
    return failure == null;
  }

  /// Re-reads the thread after a write, so the bubble on screen is the row the
  /// server has even when realtime is down. A failed read leaves the list as it
  /// is: the write itself already succeeded.
  Future<void> _reload() async {
    final useCase = _load;
    if (useCase == null) return;
    final result = await useCase();
    result.fold((_) {}, (messages) => _messages = messages);
  }

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    await _run(() async {
      final result = await useCase();
      return result.fold(
        (failure) => failure,
        (messages) {
          _messages = messages;
          return null;
        },
      );
    });
    _subscribe();
    _subscribeTyping();
  }

  bool _loadingOlder = false;
  bool _reachedStart = false;

  /// True once the oldest message ever sent is on screen: the read returns an
  /// empty page and there is nothing further back to ask for.
  bool get reachedStart => _reachedStart;

  /// Reads the page before the oldest message on screen.
  ///
  /// The thread is anchored to the bottom, so scrolling up is the only way to
  /// ask for it. One page at a time, never two at once, and the messages already
  /// on screen win if a page overlaps them.
  Future<void> loadOlder() async {
    final useCase = _loadOlder;
    if (useCase == null ||
        _loadingOlder ||
        _reachedStart ||
        _messages.isEmpty) {
      return;
    }
    _loadingOlder = true;
    try {
      final oldest = _messages.first.sentAt;
      final result = await useCase(oldest);
      result.fold(
        (failure) => _failure = failure,
        (older) {
          final known = _messages.map((message) => message.id).toSet();
          final fresh = older.where((message) => !known.contains(message.id));
          if (fresh.isEmpty) {
            // The server has nothing older, or only what is already here.
            _reachedStart = true;
            return;
          }
          _messages = [...fresh, ..._messages];
        },
      );
      _emit();
    } finally {
      _loadingOlder = false;
    }
  }

  void _subscribe() {
    final useCase = _watch;
    if (useCase == null) return;
    _subscription?.cancel();
    _subscription = useCase().listen(
      (messages) {
        _messages = messages;
        _live = true;
        _emit();
      },
      onError: (Object _) {
        // The socket dropped. The conversation on screen stays, and the screen
        // goes back to saying when it was last read.
        _live = false;
        _emit();
      },
      onDone: () {
        _live = false;
        _emit();
      },
      cancelOnError: false,
    );
  }

  void _subscribeTyping() {
    final useCase = _watchTyping;
    if (useCase == null) return;
    _typingSubscription?.cancel();
    _typingSubscription = useCase().listen(
      (typing) {
        if (typing == _peerTyping) return;
        _peerTyping = typing;
        _emit();
      },
      onError: (Object _) {
        // Presence is a hint. Losing it costs the hint, not the thread.
        if (_peerTyping) {
          _peerTyping = false;
          _emit();
        }
      },
      cancelOnError: false,
    );
  }

  /// Called on every keystroke. Tracks typing once, then stops it after three
  /// quiet seconds, so holding a conversation does not send a message per letter.
  void notifyTyping() {
    final set = _setTyping;
    if (set == null) return;
    if (!_typingSent) {
      _typingSent = true;
      set(true);
    }
    _typingOff?.cancel();
    _typingOff = Timer(const Duration(seconds: 3), () {
      _typingSent = false;
      set(false);
    });
  }

  /// Sends a message.
  ///
  /// The bubble appears at once with its real state: a message that has not
  /// reached the server is never shown as sent. A successful send re-reads the
  /// thread, so the bubble on screen is the row that exists even when realtime
  /// is down.
  Future<bool> send(String body) async {
    final useCase = _send;
    if (useCase == null) return false;
    final trimmed = body.trim();
    if (trimmed.isEmpty) return false;
    final token = _uuid();
    final pending = ChatMessage(
      id: 'pending-$token',
      body: trimmed,
      sentAt: DateTime.now(),
      fromMe: true,
      clientToken: token,
      failed: true,
    );
    _queue.add(pending);
    _messages = <ChatMessage>[..._messages, pending];
    _emit();

    return _run(() async {
      final result = await useCase(trimmed, clientToken: token);
      if (result.isLeft()) {
        return result.fold((failure) => failure, (_) => null);
      }
      _queue.remove(pending);
      await _reload();
      return null;
    });
  }

  /// Uploads a file and posts the message that carries it.
  ///
  /// The bubble is on screen the moment the file is picked: a picture or a clip
  /// that waits for a ten megabyte upload reads as a frozen app. The row carries
  /// the bytes themselves until the server has the file, and a failure keeps it
  /// there with the retry the queued messages already use.
  Future<bool> sendAttachment(ChatAttachment attachment) async {
    final useCase = _sendAttachment;
    if (useCase == null) return false;
    final token = _uuid();
    final pending = ChatMessage(
      id: 'pending-$token',
      body: attachment.name,
      sentAt: DateTime.now(),
      fromMe: true,
      clientToken: token,
      failed: true,
      attachmentType: attachment.type,
      attachmentName: attachment.name,
      attachmentBytes: attachment.bytes.length,
      attachmentDurationS: attachment.seconds,
      localBytes: attachment.bytes,
    );
    _queue.add(pending);
    _pendingAttachments[token] = attachment;
    _messages = <ChatMessage>[..._messages, pending];
    _emit();

    return _run(() async {
      _uploadsInFlight++;
      _emit();
      final Either<AppFailure, Unit> result;
      try {
        result = await useCase(
          attachment,
          clientToken: token,
          onProgress: (progress) {
            _uploadProgress[token] = progress;
            _emit();
          },
        );
      } finally {
        _uploadsInFlight--;
        _emit();
      }
      if (result.isLeft()) {
        return result.fold((failure) => failure, (_) => null);
      }
      _queue.remove(pending);
      _pendingAttachments.remove(token);
      _uploadProgress.remove(token);
      await _reload();
      return null;
    });
  }

  /// Takes a message back from both sides, or hides it from this one. The
  /// thread is re-read afterwards, so what is on screen is what the server has.
  Future<bool> deleteMessage(ChatMessage message,
      {required bool forEveryone}) async {
    final useCase = _delete;
    if (useCase == null) return false;
    return _run(() async {
      final result = await useCase(message.id, forEveryone: forEveryone);
      if (result.isLeft()) {
        return result.fold((failure) => failure, (_) => null);
      }
      await _reload();
      return null;
    });
  }

  /// Sends everything still queued, oldest first. Called by the retry on the
  /// screen, and after a send succeeds again.
  Future<void> flushQueue() async {
    if (_flushing || _queue.isEmpty || _send == null) return;
    _flushing = true;
    _emit();
    try {
      for (final message in List<ChatMessage>.from(_queue)) {
        final attachment = _pendingAttachments[message.clientToken];
        final ok = await _run(() async {
          if (attachment != null) {
            _uploadsInFlight++;
            _emit();
            final Either<AppFailure, Unit> result;
            try {
              result = await _sendAttachment!(
                attachment,
                clientToken: message.clientToken,
                onProgress: (progress) {
                  _uploadProgress[message.clientToken!] = progress;
                  _emit();
                },
              );
            } finally {
              _uploadsInFlight--;
              _emit();
            }
            final failure = result.fold((failure) => failure, (_) => null);
            if (failure != null) return failure;
            _pendingAttachments.remove(message.clientToken);
            _uploadProgress.remove(message.clientToken);
          } else {
            final result =
                await _send(message.body, clientToken: message.clientToken);
            final failure = result.fold((failure) => failure, (_) => null);
            if (failure != null) return failure;
          }
          _queue.remove(message);
          await _reload();
          return null;
        });
        if (!ok) break;
      }
    } finally {
      _flushing = false;
      _emit();
    }
  }

  @override
  Future<void> close() async {
    _typingOff?.cancel();
    if (_typingSent) unawaited(_setTyping?.call(false) ?? Future<void>.value());
    await _subscription?.cancel();
    await _typingSubscription?.cancel();
    return super.close();
  }

  static String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex =
        [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
