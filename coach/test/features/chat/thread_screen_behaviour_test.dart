import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/chat/data/chat_repository.dart';
import 'package:fit_club_coach/features/chat/domain/chat_failure.dart';
import 'package:fit_club_coach/features/chat/domain/chat_message.dart';
import 'package:fit_club_coach/features/chat/presentation/chat_thread_cubit.dart';
import 'package:fit_club_coach/features/chat/presentation/screens/chat_thread_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

/// A thread that answers, and refuses the first send once.
class _Thread implements ChatRepository {
  _Thread({this.failFirst = false});

  final bool failFirst;
  final List<String> sent = <String>[];
  int attempts = 0;

  @override
  Future<Either<ChatFailure, List<ChatMessage>>> loadThread(String clientId,
          {DateTime? before, int limit = 100}) async =>
      Right([
        for (final body in sent)
          ChatMessage(
            id: 'server-${sent.indexOf(body)}',
            body: body,
            sentAt: DateTime(2026, 12, 25, 9),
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
    if (failFirst && attempts == 1) return const Left(ChatFailure('offline'));
    sent.add(body);
    return const Right(unit);
  }

  @override
  Future<Either<ChatFailure, Unit>> markRead(String clientId) async => const Right(unit);

  @override
  Future<Either<ChatFailure, List<Conversation>>> loadConversations() async => const Right([]);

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

Future<void> _open(WidgetTester tester, ChatThreadCubit cubit) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: ChatThreadScreen(
      clientId: 'c1',
      clientName: 'Sara',
      controller: cubit,
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('typing and tapping send puts the words in the thread', (tester) async {
    final repo = _Thread();
    final cubit = ChatThreadCubit(repo, clientId: 'c1', clientName: 'Sara');
    addTearDown(cubit.close);
    await _open(tester, cubit);

    await tester.enterText(find.byType(TextField), 'see you at six');
    await tester.tap(find.byIcon(Icons.send_rounded).first);
    await tester.pumpAndSettle();

    expect(repo.sent, ['see you at six']);
    expect(find.text('see you at six'), findsOneWidget);
    expect(cubit.state.pending, isEmpty);
  });

  testWidgets('a send that fails keeps the row and the retry delivers it', (tester) async {
    final repo = _Thread(failFirst: true);
    final cubit = ChatThreadCubit(repo, clientId: 'c1', clientName: 'Sara');
    addTearDown(cubit.close);
    await _open(tester, cubit);

    await tester.enterText(find.byType(TextField), 'still there?');
    await tester.tap(find.byIcon(Icons.send_rounded).first);
    await tester.pumpAndSettle();

    // The words stay on screen with a retry, and the field is not cleared twice.
    expect(cubit.state.pending, hasLength(1));
    expect(cubit.state.pending.single.failed, isTrue);
    expect(find.text('still there?'), findsOneWidget);

    await cubit.retry(cubit.state.pending.single);
    await tester.pumpAndSettle();

    expect(repo.sent, ['still there?']);
    expect(cubit.state.pending, isEmpty);
    expect(find.text('still there?'), findsOneWidget);
  });
}
