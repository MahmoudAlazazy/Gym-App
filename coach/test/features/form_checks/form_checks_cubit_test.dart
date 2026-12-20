import 'package:fit_club_coach/core/error/app_exception.dart';
import 'package:fit_club_coach/features/form_checks/data/form_checks_repository.dart';
import 'package:fit_club_coach/features/form_checks/domain/form_check.dart';
import 'package:fit_club_coach/features/form_checks/presentation/form_checks_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo implements FormChecksRepository {
  _Repo({this.failReply = false});

  final bool failReply;
  final List<String> watched = <String>[];
  String? answeredId;
  String? answeredBody;

  @override
  Future<List<FormCheck>> load() async => [
        FormCheck(id: 'a', clientId: 'c1', clientName: 'Seif', createdAt: DateTime(2026, 12, 15)),
        FormCheck(
          id: 'b',
          clientId: 'c2',
          clientName: 'Noha',
          status: 'reviewed',
          reply: 'Knees out',
          createdAt: DateTime(2026, 12, 14),
        ),
      ];

  @override
  Future<void> markWatched(String id) async => watched.add(id);

  @override
  Future<void> reply({required String id, required String body}) async {
    if (failReply) throw const AppException('offline', code: 'network');
    answeredId = id;
    answeredBody = body;
  }
}

void main() {
  test('only the unanswered clips are waiting', () async {
    final controller = FormChecksCubit(_Repo());
    await controller.load();
    expect(controller.state.checks.length, 2);
    expect(controller.state.waiting.map((c) => c.id), ['a']);
  });

  test('opening a clip marks it watched once', () async {
    final repo = _Repo();
    final controller = FormChecksCubit(repo);
    await controller.load();
    await controller.watched('a');
    await controller.watched('a');
    expect(repo.watched, ['a']);
    expect(controller.byId('a')!.isWatched, isTrue);
  });

  test('an answer is sent and the list is read again', () async {
    final repo = _Repo();
    final controller = FormChecksCubit(repo);
    await controller.load();
    final ok = await controller.answer(id: 'a', body: 'Elbow in');
    expect(ok, isTrue);
    expect(controller.state.sent, isTrue);
    expect(repo.answeredId, 'a');
    expect(repo.answeredBody, 'Elbow in');
  });

  test('a failed answer is not reported as sent', () async {
    final controller = FormChecksCubit(_Repo(failReply: true));
    await controller.load();
    final ok = await controller.answer(id: 'a', body: 'Elbow in');
    expect(ok, isFalse);
    expect(controller.state.sent, isFalse);
    expect(controller.state.failed, isTrue);
  });
}
