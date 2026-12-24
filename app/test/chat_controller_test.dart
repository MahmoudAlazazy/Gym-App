import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gym_app/features/chat/domain/entities/chat_attachment.dart';
import 'package:gym_app/features/chat/domain/entities/chat_message.dart';
import 'package:gym_app/features/chat/domain/repositories/chat_repository.dart';
import 'package:gym_app/features/chat/domain/usecases/chat_usecases.dart';
import 'package:gym_app/features/chat/presentation/chat_thread_cubit.dart';
import 'package:gym_app/core/error/app_failure.dart';

/// Live chat, and what happens when the socket is not there. The read on open
/// has to work on its own, because a dropped socket must cost freshness, not
/// the conversation.

class _Fake implements ChatRepository {

  @override
  Future<Either<AppFailure, List<ChatMessage>>> olderThan(DateTime before,
          {int limit = 50}) async =>
      right(const <ChatMessage>[]);
  _Fake({this.watchFails = false});

  final bool watchFails;
  final _controller = StreamController<List<ChatMessage>>.broadcast();
  List<ChatMessage> stored = const [];

  void push(List<ChatMessage> messages) {
    stored = messages;
    _controller.add(messages);
  }

  void drop() => _controller.addError(StateError('socket gone'));

  @override
  Future<Either<AppFailure, List<ChatMessage>>> conversation() async =>
      Right(stored);

  @override
  Future<Either<AppFailure, Unit>> send(String body,
      {String? clientToken,
      void Function(double)? onProgress}) async {
    stored = [
      ...stored,
      ChatMessage(
          id: 'm${stored.length}',
          body: body,
          sentAt: DateTime(2026, 12, 14),
          fromMe: true),
    ];
    return Right(unit);
  }

  @override
  Future<Either<AppFailure, Unit>> sendAttachment(ChatAttachment attachment,
      {String? clientToken,
      void Function(double)? onProgress}) async {
    stored = [
      ...stored,
      ChatMessage(
        id: 'm${stored.length}',
        body: '',
        sentAt: DateTime(2026, 12, 14),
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
    stored = [for (final message in stored) if (message.id != messageId) message];
    return Right(unit);
  }

  @override
  Stream<bool> peerTyping() => const Stream<bool>.empty();

  @override
  Future<Either<AppFailure, Unit>> setTyping(bool typing) async => Right(unit);

  @override
  Stream<List<ChatMessage>> watch() {
    if (watchFails) return Stream.error(StateError('no realtime'));
    return _controller.stream;
  }
}

ChatThreadCubit _controller(_Fake fake) => ChatThreadCubit(
      load: LoadConversation(fake),
      send: SendChatMessage(fake),
      watch: WatchConversation(fake),
    );

void main() {
  test('a message from the coach arrives while the screen is open', () async {
    final fake = _Fake();
    final controller = _controller(fake);
    await controller.load();
    expect(controller.state.messages, isEmpty);
    expect(controller.state.live, isFalse, reason: 'nothing has arrived yet');

    fake.push([
      ChatMessage(
          id: 'm1',
          body: 'Ready for tomorrow?',
          sentAt: DateTime(2026, 12, 14),
          fromMe: false),
    ]);
    await Future<void>.delayed(Duration.zero);

    expect(controller.state.live, isTrue);
    expect(controller.state.messages.single.body, 'Ready for tomorrow?');
    controller.close();
  });

  test(
      'when the socket drops the conversation stays and the screen stops claiming live',
      () async {
    final fake = _Fake();
    final controller = _controller(fake);
    await controller.load();
    fake.push([
      ChatMessage(
          id: 'm1',
          body: 'Hello',
          sentAt: DateTime(2026, 12, 14),
          fromMe: false),
    ]);
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.live, isTrue);

    fake.drop();
    await Future<void>.delayed(Duration.zero);

    expect(controller.state.live, isFalse,
        reason: 'the screen goes back to saying when it last read');
    expect(controller.state.messages, hasLength(1),
        reason: 'nothing is lost when the socket dies');
    controller.close();
  });

  test('with no realtime at all the thread still opens', () async {
    final fake = _Fake(watchFails: true);
    fake.stored = [
      ChatMessage(
          id: 'm1',
          body: 'From before',
          sentAt: DateTime(2026, 12, 13),
          fromMe: false),
    ];
    final controller = _controller(fake);
    await controller.load();
    await Future<void>.delayed(Duration.zero);

    expect(controller.state.messages.single.body, 'From before');
    expect(controller.state.live, isFalse);
    controller.close();
  });

  test('sending keeps the words on screen even without realtime', () async {
    final fake = _Fake(watchFails: true);
    final controller = _controller(fake);
    await controller.load();

    final ok = await controller.send('On my way');
    expect(ok, isTrue);
    expect(controller.state.messages.single.body, 'On my way');
    controller.close();
  });
}
