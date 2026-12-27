import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gym_app/features/chat/domain/entities/chat_attachment.dart';
import 'package:gym_app/features/chat/domain/entities/chat_message.dart';
import 'package:gym_app/features/chat/domain/repositories/chat_repository.dart';
import 'package:gym_app/features/chat/domain/usecases/chat_usecases.dart';
import 'package:gym_app/features/chat/presentation/chat_thread_cubit.dart';
import 'package:gym_app/core/error/app_failure.dart';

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

  @override
  Future<Either<AppFailure, List<ChatMessage>>> olderThan(DateTime before,
          {int limit = 50}) async =>
      right(const <ChatMessage>[]);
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
  Future<Either<AppFailure, List<ChatMessage>>> conversation() async =>
      Right(rows);

  @override
  Stream<List<ChatMessage>> watch() => const Stream.empty();

  @override
  Future<Either<AppFailure, Unit>> send(String body,
      {String? clientToken}) async {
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
    return Right(unit);
  }

  @override
  Future<Either<AppFailure, Unit>> sendAttachment(ChatAttachment attachment,
      {String? clientToken,
      void Function(double)? onProgress}) async {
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
    return Right(unit);
  }

  @override
  Future<Either<AppFailure, Unit>> deleteMessage(String messageId,
      {required bool forEveryone}) async {
    rows = [for (final row in rows) if (row.id != messageId) row];
    return Right(unit);
  }

  @override
  Stream<bool> peerTyping() => typing.stream;

  @override
  Future<Either<AppFailure, Unit>> setTyping(bool typing) async {
    typingSent.add(typing);
    return Right(unit);
  }
}

ChatThreadCubit _controller(_Chat repo) => ChatThreadCubit(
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
    expect(controller.state.messages.length, 1, reason: 'the bubble disappeared');
    expect(controller.state.messages.single.receipt, MessageReceipt.failed);
    expect(controller.state.queued, 1);

    repo.online = true;
    await controller.flushQueue();
    expect(repo.sent, ['first']);
    expect(controller.state.queued, 0);
  });

  test('the retry carries the token it queued with, so it cannot land twice',
      () async {
    final repo = _Chat();
    final controller = _controller(repo);

    await controller.send('once');
    final token = controller.state.messages.single.clientToken;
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
    // The bubble stays, marked as not sent: a file that never left must not be
    // drawn as sent, and the retry on the screen is how it leaves later.
    expect(controller.state.messages.single.receipt, MessageReceipt.failed);
    // Nothing is in flight any more, so the attach button comes back: the file
    // is queued for the retry, not uploading.
    expect(controller.state.uploading, isFalse);
  });

  test('a failed file leaves the attach button free for the next one',
      () async {
    final repo = _Chat();
    final controller = _controller(repo);

    await controller.sendAttachment(_photo());
    // The file is queued for the retry, so the screen is not uploading and the
    // attach button is usable again.
    expect(controller.state.uploading, isFalse);
    expect(controller.state.canSendFiles, isTrue);

    repo.online = true;
    final ok = await controller.sendAttachment(_photo());
    expect(ok, isTrue);
    expect(repo.attachments, hasLength(1));
  });

  test('a photo that sends comes back as the row that exists', () async {
    final repo = _Chat()..online = true;
    final controller = _controller(repo);

    final ok = await controller.sendAttachment(_photo());
    expect(ok, isTrue);
    expect(repo.attachments.single.name, 'form.jpg');
    expect(controller.state.messages.single.attachmentName, 'form.jpg');
    expect(controller.state.messages.single.isImage, isTrue);
  });

  test('typing shows only while the other side says so', () async {
    final repo = _Chat();
    addTearDown(repo.typing.close);
    final controller = _controller(repo);
    await controller.load();
    expect(controller.state.peerTyping, isFalse);

    repo.typing.add(true);
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.peerTyping, isTrue);

    repo.typing.add(false);
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.peerTyping, isFalse);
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
    controller.close();
  });
}
