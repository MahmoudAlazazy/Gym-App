import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/features/chat/domain/entities/chat_attachment.dart';
import 'package:gym_app/features/chat/domain/entities/chat_message.dart';
import 'package:gym_app/features/chat/domain/repositories/chat_repository.dart';
import 'package:gym_app/features/chat/domain/usecases/chat_usecases.dart';
import 'package:gym_app/features/chat/presentation/chat_controller.dart';

ChatMessage _m(
        {DateTime? deliveredAt, DateTime? readAt, bool failed = false}) =>
    ChatMessage(
      id: '1',
      body: 'hi',
      sentAt: DateTime(2026, 12, 14, 9),
      fromMe: true,
      deliveredAt: deliveredAt,
      readAt: readAt,
      failed: failed,
    );

/// A repository that can be taken offline, so the queue is exercised rather
/// than described.
class _Chat implements ChatRepository {
  _Chat();

  final List<String> sent = [];
  final List<String> tokens = [];
  final List<ChatAttachment> attachments = [];
  final List<bool> typingSent = [];
  // ignore: close_sinks
  final typing = StreamController<bool>.broadcast();
  bool online = false;
  List<ChatMessage> rows = const [];

  @override
  Future<List<ChatMessage>> conversation() async => rows;

  @override
  Stream<List<ChatMessage>> watch() => const Stream.empty();

  @override
  Future<void> send(String body, {String? clientToken}) async {
    if (!online) throw StateError('offline');
    sent.add(body);
    tokens.add(clientToken ?? '');
    rows = [
      ...rows,
      ChatMessage(
        id: 'row-${sent.length}',
        body: body,
        sentAt: DateTime(2026, 12, 14, 9, 5),
        fromMe: true,
      ),
    ];
  }

  @override
  Future<void> sendAttachment(ChatAttachment attachment,
      {String? clientToken}) async {
    if (!online) throw StateError('offline');
    attachments.add(attachment);
    rows = [
      ...rows,
      ChatMessage(
        id: 'row-file-${attachments.length}',
        body: '',
        sentAt: DateTime(2026, 12, 14, 9, 6),
        fromMe: true,
        attachmentPath: 'me/${attachment.name}',
        attachmentType: attachment.type,
        attachmentName: attachment.name,
      ),
    ];
  }

  @override
  Stream<bool> peerTyping() => typing.stream;

  @override
  Future<void> setTyping(bool typing) async => typingSent.add(typing);
}

ChatController _controller(_Chat repo) => ChatController(
      load: LoadConversation(repo),
      send: SendChatMessage(repo),
      sendAttachment: SendChatAttachment(repo),
      watchTyping: WatchPeerTyping(repo),
      setTyping: SetChatTyping(repo),
    );

ChatAttachment _photo() => ChatAttachment(
      name: 'form.jpg',
      bytes: Uint8List.fromList([1, 2, 3]),
      mime: 'image/jpeg',
      type: 'image',
    );

void main() {
  test('a tick can only say what the row says', () {
    expect(_m().receipt, MessageReceipt.sent);
    expect(_m(deliveredAt: DateTime(2026, 12, 14, 9, 1)).receipt,
        MessageReceipt.delivered);
    expect(
        _m(
                deliveredAt: DateTime(2026, 12, 14, 9, 1),
                readAt: DateTime(2026, 12, 14, 9, 2))
            .receipt,
        MessageReceipt.read);
    // A message that never reached the server is not shown as sent.
    expect(_m(failed: true).receipt, MessageReceipt.failed);
  });

  test('a failed send stays on screen as not sent, and a retry sends it once',
      () async {
    final repo = _Chat();
    final controller = _controller(repo);

    await controller.send('first');
    expect(controller.messages.length, 1, reason: 'the bubble disappeared');
    expect(controller.messages.single.receipt, MessageReceipt.failed);
    expect(controller.queued, 1);

    repo.online = true;
    await controller.flushQueue();
    expect(repo.sent, ['first']);
    expect(controller.queued, 0);
  });

  test('the retry carries the token it queued with, so it cannot land twice',
      () async {
    final repo = _Chat();
    final controller = _controller(repo);

    await controller.send('once');
    final token = controller.messages.single.clientToken;
    expect(token, isNotNull, reason: 'a queued message needs its token');

    repo.online = true;
    await controller.flushQueue();
    expect(repo.tokens, [token]);
    expect(repo.sent.length, 1);
  });

  test(
      'a photo that fails to send is not drawn as sent, and nothing is claimed',
      () async {
    final repo = _Chat();
    final controller = _controller(repo);

    final ok = await controller.sendAttachment(_photo());
    expect(ok, isFalse);
    expect(repo.attachments, isEmpty);
    // The thread did not gain a bubble for a file that never left.
    expect(controller.messages, isEmpty);
    expect(controller.uploading, isFalse);
  });

  test('a photo that sends comes back as the row that exists', () async {
    final repo = _Chat()..online = true;
    final controller = _controller(repo);

    final ok = await controller.sendAttachment(_photo());
    expect(ok, isTrue);
    expect(repo.attachments.single.name, 'form.jpg');
    expect(controller.messages.single.attachmentName, 'form.jpg');
    expect(controller.messages.single.isImage, isTrue);
  });

  test('typing shows only while the other side says so', () async {
    final repo = _Chat();
    addTearDown(repo.typing.close);
    final controller = _controller(repo);
    await controller.load();
    expect(controller.peerTyping, isFalse);

    repo.typing.add(true);
    await Future<void>.delayed(Duration.zero);
    expect(controller.peerTyping, isTrue);

    repo.typing.add(false);
    await Future<void>.delayed(Duration.zero);
    expect(controller.peerTyping, isFalse);
  });

  test('typing is tracked once, then stopped after the quiet window', () async {
    final repo = _Chat();
    final controller = _controller(repo);
    await controller.load();

    controller.notifyTyping();
    controller.notifyTyping();
    expect(repo.typingSent, [true], reason: 'one track per burst, not per key');

    await Future<void>.delayed(const Duration(seconds: 4));
    expect(repo.typingSent, [true, false]);
    controller.dispose();
  });
}
