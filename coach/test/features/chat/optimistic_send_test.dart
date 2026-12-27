import 'dart:async';

import 'package:fit_club_coach/features/chat/data/chat_repository.dart';
import 'package:fit_club_coach/features/chat/domain/chat_failure.dart';
import 'package:fit_club_coach/features/chat/domain/chat_message.dart';
import 'package:fit_club_coach/features/chat/presentation/chat_thread_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

/// A repository whose send waits for the test, so the test can look at the
/// screen's state while the server has not answered yet.
class _GatedRepository implements ChatRepository {
  _GatedRepository({this.failFirst = false});

  final bool failFirst;
  final List<String> sent = <String>[];
  Completer<void>? gate;
  int attempts = 0;

  @override
  Future<Either<ChatFailure, List<Conversation>>> loadConversations() async =>
      const Right([]);

  @override
  Future<Either<ChatFailure, List<ChatMessage>>> loadThread(String clientId,
          {DateTime? before, int limit = 100}) async =>
      Right([
        for (final body in sent)
          ChatMessage(
            id: 'server-${sent.indexOf(body)}',
            body: body,
            sentAt: DateTime(2026, 12, 19, 9),
            fromMe: true,
          ),
      ]);

  @override
  Stream<List<ChatMessage>> watchThread(String clientId) => const Stream.empty();

  @override
  Future<Either<ChatFailure, Unit>> send({
    required String clientId,
    required String body,
    String? attachmentUrl,
    String? attachmentType,
    int? attachmentDurationSeconds,
  }) async {
    attempts++;
    final waiting = gate;
    if (waiting != null) await waiting.future;
    if (failFirst && attempts == 1) return const Left(ChatFailure('offline'));
    sent.add(body);
    return const Right(unit);
  }

  @override
  Future<Either<ChatFailure, String>> uploadChatPhoto(
          {required List<int> bytes, required String extension}) async =>
      const Right('https://example.test/photo.jpg');

  @override
  Future<Either<ChatFailure, String>> uploadVoice(
          {required List<int> bytes, required String extension}) async =>
      const Right('https://example.test/note.m4a');

  @override
  Future<Either<ChatFailure, Unit>> deleteMessage(String clientId, String messageId,
      {required bool forEveryone}) async {
    sent.removeWhere((body) => body.isEmpty);
    return const Right(unit);
  }

  @override
  Future<Either<ChatFailure, Unit>> markRead(String clientId) async => const Right(unit);
}

void main() {
  test('the words are in the thread before the server answers', () async {
    final repo = _GatedRepository()..gate = Completer<void>();
    final cubit = ChatThreadCubit(repo, clientId: 'c1', clientName: 'Mahmoud');

    final sending = cubit.queueText('hello');

    // The row is on screen with the send still open.
    expect(cubit.state.pending, hasLength(1));
    expect(cubit.state.pending.single.body, 'hello');
    expect(cubit.state.pending.single.failed, isFalse);

    repo.gate!.complete();
    await sending;

    expect(cubit.state.pending, isEmpty);
    expect(cubit.state.messages.single.body, 'hello');
  });

  test('a send that fails keeps the row, and the retry clears it', () async {
    final repo = _GatedRepository(failFirst: true);
    final cubit = ChatThreadCubit(repo, clientId: 'c1', clientName: 'Mahmoud');

    await cubit.queueText('hello again');

    expect(cubit.state.pending, hasLength(1));
    expect(cubit.state.pending.single.failed, isTrue);

    await cubit.retry(cubit.state.pending.single);

    expect(cubit.state.pending, isEmpty);
    expect(cubit.state.messages.single.body, 'hello again');
  });

  test('a recorded note shows with its length while it uploads', () async {
    final repo = _GatedRepository()..gate = Completer<void>();
    final cubit = ChatThreadCubit(repo, clientId: 'c1', clientName: 'Mahmoud');

    final sending = cubit.queueVoice([1, 2, 3], 'm4a', seconds: 7);

    expect(cubit.state.pending.single.isAudio, isTrue);
    expect(cubit.state.pending.single.seconds, 7);

    repo.gate!.complete();
    await sending;

    expect(cubit.state.pending, isEmpty);
  });
}
