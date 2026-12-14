import '../../../core/state/controller.dart';
import '../domain/entities/chat_message.dart';
import '../domain/usecases/chat_usecases.dart';

class ChatController extends Controller {
  ChatController({LoadConversation? load, SendChatMessage? send})
      : _load = load,
        _send = send;

  final LoadConversation? _load;
  final SendChatMessage? _send;

  List<ChatMessage> _messages = const [];

  List<ChatMessage> get messages => _messages;
  bool get isDemo => _load == null || _send == null;

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    await run(() async {
      _messages = await useCase();
    });
  }

  /// Sends and re-reads, so the bubble on screen is the row that exists. Returns
  /// false when nothing was sent, and the screen keeps the text.
  Future<bool> send(String body) async {
    final useCase = _send;
    if (useCase == null) return false;
    final ok = await run(() async {
      await useCase(body);
      _messages = await _load!.call();
    });
    return ok;
  }
}
