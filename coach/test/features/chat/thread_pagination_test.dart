import 'package:fit_club_coach/features/chat/data/chat_repository.dart';
import 'package:fit_club_coach/features/chat/domain/chat_failure.dart';
import 'package:fit_club_coach/features/chat/domain/chat_message.dart';
import 'package:fit_club_coach/features/chat/presentation/chat_thread_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

/// A thread long enough that the first page cannot hold it: the cubit asks for
/// the page before the oldest message and puts it in front, once.
class _PagedChat implements ChatRepository {
  _PagedChat(this.all);

  final List<ChatMessage> all;
  final List<DateTime?> askedBefore = [];

  @override
  Future<Either<ChatFailure, List<ChatMessage>>> loadThread(String clientId,
      {DateTime? before, int limit = 100}) async {
    askedBefore.add(before);
    final upTo = before == null ? all : all.where((m) => m.sentAt.isBefore(before)).toList();
    final page = upTo.length <= limit ? upTo : upTo.sublist(upTo.length - limit);
    return Right(page);
  }

  @override
  Stream<List<ChatMessage>> watchThread(String clientId) => const Stream.empty();

  /// Reading a thread marks it read; this test is about the pages, so the mark
  /// is answered without a server.
  @override
  Future<Either<ChatFailure, Unit>> markRead(String clientId) async => const Right(unit);

  // The rest of the contract is not what this test is about.
  @override
  Future<Either<ChatFailure, List<Conversation>>> loadConversations() async => const Right([]);

  @override
  Future<Either<ChatFailure, Unit>> send({
    required String clientId,
    required String body,
    String? attachmentUrl,
    String? attachmentType,
    int? attachmentDurationSeconds,
  }) async =>
      const Right(unit);

  @override
  Future<Either<ChatFailure, String>> uploadChatPhoto(
          {required List<int> bytes, required String extension}) async =>
      const Right('');

  @override
  Future<Either<ChatFailure, String>> uploadVoice(
          {required List<int> bytes, required String extension}) async =>
      const Right('');

  @override
  Future<Either<ChatFailure, Unit>> deleteMessage(String clientId, String messageId,
          {required bool forEveryone}) async =>
      const Right(unit);
}

List<ChatMessage> _thread(int count) => [
      for (var i = 0; i < count; i++)
        ChatMessage(
          id: 'm$i',
          body: 'message $i',
          sentAt: DateTime(2026, 12, 25, 8).add(Duration(minutes: i)),
          fromMe: i.isEven,
        ),
    ];

void main() {
  test('scrolling to the top asks for the page before the oldest message', () async {
    final repo = _PagedChat(_thread(150));
    final cubit = ChatThreadCubit(repo, clientId: 'c1', clientName: 'Sara');
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state.messages, hasLength(100));
    expect(cubit.state.hasMore, isTrue);

    await cubit.loadOlder();

    expect(repo.askedBefore.last, _thread(150)[50].sentAt);
    expect(cubit.state.messages, hasLength(150));
    expect(cubit.state.messages.first.id, 'm0');
    // The first page is still on screen, unchanged and in order.
    expect(cubit.state.messages.last.id, 'm149');
  });

  test('a page that comes back short ends the thread', () async {
    final repo = _PagedChat(_thread(120));
    final cubit = ChatThreadCubit(repo, clientId: 'c1', clientName: 'Sara');
    addTearDown(cubit.close);

    await cubit.load();
    await cubit.loadOlder();

    expect(cubit.state.messages, hasLength(120));
    expect(cubit.state.hasMore, isFalse);

    // Nothing older is asked for again.
    final asked = repo.askedBefore.length;
    await cubit.loadOlder();
    expect(repo.askedBefore, hasLength(asked));
  });

  test('a page is not asked for twice while one is on its way', () async {
    final repo = _PagedChat(_thread(150));
    final cubit = ChatThreadCubit(repo, clientId: 'c1', clientName: 'Sara');
    addTearDown(cubit.close);

    await cubit.load();
    final before = repo.askedBefore.length;
    await Future.wait([cubit.loadOlder(), cubit.loadOlder()]);

    expect(repo.askedBefore.length, before + 1, reason: 'asks=${repo.askedBefore}');
  });
}
