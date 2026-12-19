import 'dart:async';

import 'package:fit_club_coach/features/chat/data/chat_repository.dart';
import 'package:fit_club_coach/features/chat/domain/chat_message.dart';
import 'package:fit_club_coach/features/chat/presentation/chat_controllers.dart';
import 'package:flutter_test/flutter_test.dart';

/// A repository whose send waits for the test, so the test can look at the
/// screen's state while the server has not answered yet.
class _GatedRepository implements ChatRepository {
  _GatedRepository({this.failFirst = false});

  final bool failFirst;
  final List<String> sent = <String>[];
  Completer<void>? gate;
  int attempts = 0;

  @override
  Future<List<Conversation>> loadConversations() async => const [];

  @override
  Future<List<ChatMessage>> loadThread(String clientId) async => [
        for (final body in sent)
          ChatMessage(
            id: 'server-${sent.indexOf(body)}',
            body: body,
            sentAt: DateTime(2026, 12, 19, 9),
            fromMe: true,
          ),
      ];

  @override
  Stream<List<ChatMessage>> watchThread(String clientId) => const Stream.empty();

  @override
  Future<void> send({
    required String clientId,
    required String body,
    String? attachmentUrl,
    String? attachmentType,
    int? attachmentDurationSeconds,
  }) async {
    attempts++;
    final waiting = gate;
    if (waiting != null) await waiting.future;
    if (failFirst && attempts == 1) throw StateError('offline');
    sent.add(body);
  }

  @override
  Future<String> uploadChatPhoto({required List<int> bytes, required String extension}) async =>
      'https://example.test/photo.jpg';

  @override
  Future<String> uploadVoice({required List<int> bytes, required String extension}) async =>
      'https://example.test/note.m4a';

  @override
  Future<void> deleteMessage(String clientId, String messageId,
      {required bool forEveryone}) async {
    sent.removeWhere((body) => body.isEmpty);
  }

  @override
  Future<void> markRead(String clientId) async {}
}

void main() {
  test('the words are in the thread before the server answers', () async {
    final repo = _GatedRepository()..gate = Completer<void>();
    final controller = ChatThreadController(repo, clientId: 'c1', clientName: 'Mahmoud');

    final sending = controller.queueText('hello');

    // The row is on screen with the send still open.
    expect(controller.pending, hasLength(1));
    expect(controller.pending.single.body, 'hello');
    expect(controller.pending.single.failed, isFalse);

    repo.gate!.complete();
    await sending;

    expect(controller.pending, isEmpty);
    expect(controller.messages.single.body, 'hello');
  });

  test('a send that fails keeps the row, and the retry clears it', () async {
    final repo = _GatedRepository(failFirst: true);
    final controller = ChatThreadController(repo, clientId: 'c1', clientName: 'Mahmoud');

    await controller.queueText('hello again');

    expect(controller.pending, hasLength(1));
    expect(controller.pending.single.failed, isTrue);

    await controller.retry(controller.pending.single);

    expect(controller.pending, isEmpty);
    expect(controller.messages.single.body, 'hello again');
  });

  test('a recorded note shows with its length while it uploads', () async {
    final repo = _GatedRepository()..gate = Completer<void>();
    final controller = ChatThreadController(repo, clientId: 'c1', clientName: 'Mahmoud');

    final sending = controller.queueVoice([1, 2, 3], 'm4a', seconds: 7);

    expect(controller.pending.single.isAudio, isTrue);
    expect(controller.pending.single.seconds, 7);

    repo.gate!.complete();
    await sending;

    expect(controller.pending, isEmpty);
  });
}
