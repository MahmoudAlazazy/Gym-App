import 'dart:async';

import '../../../core/state/controller.dart';
import '../data/chat_repository.dart';
import '../domain/chat_message.dart';

/// The coach's inbox: one row per client with the last word and the unread
/// count.
class ConversationsController extends Controller {
  ConversationsController(this._repo);

  final ChatRepository _repo;

  List<Conversation> _conversations = const [];
  List<Conversation> get conversations => _conversations;

  int get unreadTotal => _conversations.fold(0, (sum, c) => sum + c.unread);

  Future<void> load() async {
    await run(() async {
      _conversations = await _repo.loadConversations();
    });
  }
}

/// One thread, live while the screen is open.
///
/// The read on open is the fallback for a socket that never connects or drops
/// later. [live] says which of the two is feeding the screen, and the screen
/// only says it is not live when it actually is not.
class ChatThreadController extends Controller {
  ChatThreadController(
    this._repo, {
    required this.clientId,
    required this.clientName,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ChatRepository _repo;
  final String clientId;
  final String clientName;
  final DateTime Function() _clock;

  List<ChatMessage> _messages = const [];
  StreamSubscription<List<ChatMessage>>? _subscription;
  bool _live = false;
  DateTime? _loadedAt;

  List<ChatMessage> get messages => _messages;
  bool get live => _live;
  DateTime? get loadedAt => _loadedAt;

  Future<void> load() async {
    final ok = await run(() async {
      _messages = await _repo.loadThread(clientId);
      _loadedAt = _clock();
    });
    if (!ok) return;
    await _repo.markRead(clientId);
    _subscribe();
  }

  void _subscribe() {
    _subscription?.cancel();
    _subscription = _repo.watchThread(clientId).listen(
      (messages) {
        _messages = messages;
        _live = true;
        _loadedAt = _clock();
        notifyListeners();
      },
      onError: (Object _) {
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

  /// Sends and re-reads, so the bubble on screen is the row that exists even if
  /// realtime is down.
  Future<bool> send(String body, {String? attachmentUrl, String? attachmentType}) async {
    final text = body.trim();
    if (text.isEmpty && attachmentUrl == null) return false;
    final ok = await run(() async {
      await _repo.send(
        clientId: clientId,
        body: text,
        attachmentUrl: attachmentUrl,
        attachmentType: attachmentType,
      );
      _messages = await _repo.loadThread(clientId);
    });
    return ok;
  }

  /// Stores the picture, then sends it as a message. A failed upload sends
  /// nothing, so the thread never shows a message pointing at a missing file.
  Future<bool> sendPhoto(List<int> bytes, String extension) async {
    final ok = await run(() async {
      final url = await _repo.uploadChatPhoto(bytes: bytes, extension: extension);
      await _repo.send(clientId: clientId, body: '', attachmentUrl: url, attachmentType: 'image');
      _messages = await _repo.loadThread(clientId);
    });
    return ok;
  }

  /// Stores a recorded note, then sends it as a message with that file. The
  /// length the recorder measured travels with the message, so the bubble can
  /// show it without waiting for a player to read the file.
  Future<bool> sendVoice(List<int> bytes, String extension, {int? seconds}) async {
    final ok = await run(() async {
      final url = await _repo.uploadVoice(bytes: bytes, extension: extension);
      await _repo.send(
        clientId: clientId,
        body: '',
        attachmentUrl: url,
        attachmentType: 'audio',
        attachmentDurationSeconds: seconds,
      );
      _messages = await _repo.loadThread(clientId);
    });
    return ok;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
