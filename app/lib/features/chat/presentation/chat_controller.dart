import 'dart:async';

import '../../../core/state/controller.dart';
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
  })  : _load = load,
        _send = send,
        _watch = watch;

  final LoadConversation? _load;
  final SendChatMessage? _send;
  final WatchConversation? _watch;

  List<ChatMessage> _messages = const [];
  StreamSubscription<List<ChatMessage>>? _subscription;
  bool _live = false;

  List<ChatMessage> get messages => _messages;
  bool get isDemo => _load == null || _send == null;

  /// True while realtime is feeding the list.
  bool get live => _live;

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    await run(() async {
      _messages = await useCase();
    });
    _subscribe();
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

  /// Sends and re-reads, so the bubble on screen is the row that exists even if
  /// realtime is down. Returns false when nothing was sent.
  Future<bool> send(String body) async {
    final useCase = _send;
    if (useCase == null) return false;
    final ok = await run(() async {
      await useCase(body);
      _messages = await _load!.call();
    });
    return ok;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
