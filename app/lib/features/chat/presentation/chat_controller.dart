import 'dart:async';
import 'dart:math';

import '../../../core/state/controller.dart';
import '../domain/entities/chat_attachment.dart';
import '../domain/entities/chat_message.dart';
import '../domain/usecases/chat_usecases.dart';

/// The thread's state, live while the screen is open.
///
/// The read on open still happens: it is the fallback for a socket that never
/// connects or drops later, so the screen always has the conversation even when
/// realtime is down. [live] says which of the two is currently feeding it, and
/// the screen only apologises for being stale when it actually is.
class ChatController extends Controller {
  ChatController({
    LoadConversation? load,
    SendChatMessage? send,
    WatchConversation? watch,
    SendChatAttachment? sendAttachment,
    DeleteChatMessage? delete,
    WatchPeerTyping? watchTyping,
    SetChatTyping? setTyping,
  })  : _load = load,
        _send = send,
        _watch = watch,
        _sendAttachment = sendAttachment,
        _delete = delete,
        _watchTyping = watchTyping,
        _setTyping = setTyping;

  final LoadConversation? _load;
  final SendChatMessage? _send;
  final WatchConversation? _watch;
  final SendChatAttachment? _sendAttachment;
  final DeleteChatMessage? _delete;
  final WatchPeerTyping? _watchTyping;
  final SetChatTyping? _setTyping;

  List<ChatMessage> _messages = const [];

  /// Messages typed while the network was away. They are shown, marked as not
  /// sent, and flushed in order when a send succeeds again.
  final List<ChatMessage> _queue = [];
  bool _flushing = false;
  StreamSubscription<List<ChatMessage>>? _subscription;
  StreamSubscription<bool>? _typingSubscription;
  bool _live = false;
  bool _peerTyping = false;
  /// Files waiting for the network, by the token their message carries.
  final Map<String, ChatAttachment> _pendingAttachments = {};

  /// How much of each file has gone up, by the same token.
  final Map<String, double> _uploadProgress = {};

  /// The share of a file that has been uploaded, for the bubble's own bar.
  /// Null when the message carries no file.
  double? progressFor(String? token) =>
      token == null ? null : _uploadProgress[token];
  bool _typingSent = false;
  Timer? _typingOff;

  List<ChatMessage> get messages => _messages;
  bool get isDemo => _load == null || _send == null;

  /// True while realtime is feeding the list.
  bool get live => _live;

  /// How many messages are waiting for the network.
  int get queued => _queue.length;

  /// True while the other person is typing, from presence on the thread.
  bool get peerTyping => _peerTyping;

  /// True while a file is on its way to the bucket.
  bool get uploading => _pendingAttachments.isNotEmpty;

  /// True when the screen can send a file: the bucket path needs a backend.
  bool get canSendFiles => _sendAttachment != null;

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    await run(() async {
      _messages = await useCase();
    });
    _subscribe();
    _subscribeTyping();
  }

  void _subscribe() {
    final useCase = _watch;
    if (useCase == null) return;
    _subscription?.cancel();
    _subscription = useCase().listen(
      (messages) {
        _messages = messages;
        _live = true;
        notifyListeners();
      },
      onError: (Object _) {
        // The socket dropped. The conversation on screen stays, and the screen
        // goes back to saying when it was last read.
        _live = false;
        notifyListeners();
      },
      onDone: () {
        _live = false;
        notifyListeners();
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
        notifyListeners();
      },
      onError: (Object _) {
        // Presence is a hint. Losing it costs the hint, not the thread.
        if (_peerTyping) {
          _peerTyping = false;
          notifyListeners();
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
    _messages = [..._messages, pending];
    notifyListeners();

    final ok = await run(() async {
      await useCase(trimmed, clientToken: token);
      _queue.remove(pending);
      _messages = await _load!.call();
    });
    notifyListeners();
    return ok;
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
      localBytes: attachment.bytes,
    );
    _queue.add(pending);
    _pendingAttachments[token] = attachment;
    _messages = [..._messages, pending];
    notifyListeners();

    final ok = await run(() async {
      await useCase(
        attachment,
        clientToken: token,
        onProgress: (progress) {
          _uploadProgress[token] = progress;
          notifyListeners();
        },
      );
      _queue.remove(pending);
      _pendingAttachments.remove(token);
      _uploadProgress.remove(token);
      _messages = await _load!.call();
    });
    notifyListeners();
    return ok;
  }

  /// Takes a message back from both sides, or hides it from this one. The
  /// thread is re-read afterwards, so what is on screen is what the server has.
  Future<bool> deleteMessage(ChatMessage message, {required bool forEveryone}) async {
    final useCase = _delete;
    if (useCase == null) return false;
    final ok = await run(() async {
      await useCase(message.id, forEveryone: forEveryone);
      _messages = await _load!.call();
    });
    notifyListeners();
    return ok;
  }

  /// Sends everything still queued, oldest first. Called by the retry on the
  /// screen, and after a send succeeds again.
  Future<void> flushQueue() async {
    if (_flushing || _queue.isEmpty || _send == null) return;
    _flushing = true;
    notifyListeners();
    try {
      for (final message in List<ChatMessage>.from(_queue)) {
        final attachment = _pendingAttachments[message.clientToken];
        final ok = await run(() async {
          if (attachment != null) {
            await _sendAttachment!(
              attachment,
              clientToken: message.clientToken,
              onProgress: (progress) {
                _uploadProgress[message.clientToken!] = progress;
                notifyListeners();
              },
            );
            _pendingAttachments.remove(message.clientToken);
            _uploadProgress.remove(message.clientToken);
          } else {
            await _send!(message.body, clientToken: message.clientToken);
          }
          _queue.remove(message);
          _messages = await _load!.call();
        });
        if (!ok) break;
      }
    } finally {
      _flushing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _typingOff?.cancel();
    if (_typingSent) _setTyping?.call(false);
    _subscription?.cancel();
    _typingSubscription?.cancel();
    super.dispose();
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
