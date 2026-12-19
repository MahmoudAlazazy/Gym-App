import 'dart:async';
import 'dart:typed_data';

import 'package:gym_app/features/chat/domain/entities/chat_attachment.dart';
import 'package:gym_app/features/chat/domain/entities/chat_message.dart';
import 'package:gym_app/features/chat/domain/repositories/chat_repository.dart';
import 'package:gym_app/features/chat/domain/usecases/chat_usecases.dart';
import 'package:gym_app/features/chat/presentation/chat_controller.dart';
import 'package:flutter_test/flutter_test.dart';

/// A repository whose attachment upload waits for the test, so the test can
/// look at the thread while the file is still on its way.
class _GatedRepository implements ChatRepository {
  final List<ChatMessage> rows = <ChatMessage>[];
  Completer<void>? gate;
  bool failFirst = false;
  int attempts = 0;

  @override
  Future<List<ChatMessage>> conversation() async => List<ChatMessage>.from(rows);

  @override
  Stream<List<ChatMessage>> watch() => const Stream<List<ChatMessage>>.empty();

  @override
  Future<void> send(String body, {String? clientToken}) async {
    rows.add(ChatMessage(
        id: 'server-${rows.length}', body: body, sentAt: DateTime(2026, 12, 19), fromMe: true));
  }

  @override
  Future<void> sendAttachment(ChatAttachment attachment,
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
  }

  @override
  Future<void> deleteMessage(String messageId, {required bool forEveryone}) async {
    rows.removeWhere((m) => m.id == messageId);
  }

  @override
  Stream<bool> peerTyping() => const Stream<bool>.empty();

  @override
  Future<void> setTyping(bool typing) async {}
}

ChatAttachment _clip() => ChatAttachment(
      name: 'clip.mp4',
      bytes: Uint8List.fromList(List<int>.filled(2048, 7)),
      mime: 'video/mp4',
      type: 'video',
    );

ChatController _controller(_GatedRepository repo) => ChatController(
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
    expect(controller.messages, hasLength(1));
    expect(controller.messages.single.localBytes, isNotNull);
    expect(controller.uploading, isTrue);

    repo.gate!.complete();
    await sending;

    expect(controller.messages.single.mediaUrl, 'https://example.test/clip.mp4');
    expect(controller.uploading, isFalse);
  });

  test('a clip that fails stays with a retry, and the retry sends it', () async {
    final repo = _GatedRepository()..failFirst = true;
    final controller = _controller(repo);

    await controller.sendAttachment(_clip());

    expect(controller.messages.single.failed, isTrue);
    expect(controller.queued, 1);

    await controller.flushQueue();

    expect(controller.messages.single.failed, isFalse);
    expect(controller.messages.single.mediaUrl, 'https://example.test/clip.mp4');
  });
}
