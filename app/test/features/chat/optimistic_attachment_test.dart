import 'dart:async';
import 'dart:typed_data';

import 'package:gym_app/features/chat/domain/entities/chat_attachment.dart';
import 'package:gym_app/features/chat/domain/entities/chat_message.dart';
import 'package:gym_app/features/chat/domain/repositories/chat_repository.dart';
import 'package:gym_app/features/chat/domain/usecases/chat_usecases.dart';
import 'package:gym_app/features/chat/presentation/chat_thread_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gym_app/core/error/app_failure.dart';

/// A repository whose attachment upload waits for the test, so the test can
/// look at the thread while the file is still on its way.
class _GatedRepository implements ChatRepository {

  @override
  Future<Either<AppFailure, List<ChatMessage>>> olderThan(DateTime before,
          {int limit = 50}) async =>
      right(const <ChatMessage>[]);
  final List<ChatMessage> rows = <ChatMessage>[];
  Completer<void>? gate;
  bool failFirst = false;
  int attempts = 0;

  @override
  Future<Either<AppFailure, List<ChatMessage>>> conversation() async =>
      Right(List<ChatMessage>.from(rows));

  @override
  Stream<List<ChatMessage>> watch() => const Stream<List<ChatMessage>>.empty();

  @override
  Future<Either<AppFailure, Unit>> send(String body,
      {String? clientToken}) async {
    rows.add(ChatMessage(
        id: 'server-${rows.length}', body: body, sentAt: DateTime(2026, 12, 19), fromMe: true));
    return Right(unit);
  }

  @override
  Future<Either<AppFailure, Unit>> sendAttachment(ChatAttachment attachment,
      {String? clientToken, void Function(double progress)? onProgress}) async {
    attempts++;
    onProgress?.call(0.5);
    final waiting = gate;
    if (waiting != null) await waiting.future;
    if (failFirst && attempts == 1) throw StateError('offline');
    rows.add(ChatMessage(
      id: 'server-${rows.length}',
      body: attachment.name,
      sentAt: DateTime(2026, 12, 19),
      fromMe: true,
      attachmentType: attachment.type,
      attachmentName: attachment.name,
      mediaUrl: 'https://example.test/clip.mp4',
    ));
    return Right(unit);
  }

  @override
  Future<Either<AppFailure, Unit>> deleteMessage(String messageId,
      {required bool forEveryone}) async {
    rows.removeWhere((m) => m.id == messageId);
    return Right(unit);
  }

  @override
  Stream<bool> peerTyping() => const Stream<bool>.empty();

  @override
  Future<Either<AppFailure, Unit>> setTyping(bool typing) async => Right(unit);
}

ChatAttachment _clip() => ChatAttachment(
      name: 'clip.mp4',
      bytes: Uint8List.fromList(List<int>.filled(2048, 7)),
      mime: 'video/mp4',
      type: 'video',
    );

ChatThreadCubit _controller(_GatedRepository repo) => ChatThreadCubit(
      load: LoadConversation(repo),
      send: SendChatMessage(repo),
      watch: WatchConversation(repo),
      sendAttachment: SendChatAttachment(repo),
      watchTyping: WatchPeerTyping(repo),
      setTyping: SetChatTyping(repo),
    );

void main() {
  test('a clip is in the thread before its upload ends', () async {
    final repo = _GatedRepository()..gate = Completer<void>();
    final controller = _controller(repo);

    final sending = controller.sendAttachment(_clip());

    // On screen with the file's own bytes, and the upload still open.
    expect(controller.state.messages, hasLength(1));
    expect(controller.state.messages.single.localBytes, isNotNull);
    expect(controller.state.uploading, isTrue);

    repo.gate!.complete();
    await sending;

    expect(controller.state.messages.single.mediaUrl, 'https://example.test/clip.mp4');
    expect(controller.state.uploading, isFalse);
  });

  test('a clip that fails stays with a retry, and the retry sends it', () async {
    final repo = _GatedRepository()..failFirst = true;
    final controller = _controller(repo);

    await controller.sendAttachment(_clip());

    expect(controller.state.messages.single.failed, isTrue);
    expect(controller.state.queued, 1);

    await controller.flushQueue();

    expect(controller.state.messages.single.failed, isFalse);
    expect(controller.state.messages.single.mediaUrl, 'https://example.test/clip.mp4');
  });
}
