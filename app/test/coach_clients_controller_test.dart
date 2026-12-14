// The coach's client list.
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/coach_clients/domain/entities/coach_client.dart';
import 'package:gym_app/features/coach_clients/domain/repositories/coach_clients_repository.dart';
import 'package:gym_app/features/coach_clients/domain/usecases/load_my_clients.dart';
import 'package:gym_app/features/coach_clients/presentation/coach_clients_controller.dart';

class _FakeClients implements CoachClientsRepository {
  _FakeClients({this.rows = const [], this.error});

  final List<CoachClient> rows;
  final Object? error;

  @override
  Future<List<CoachClient>> myClients() async {
    if (error != null) throw error!;
    return rows;
  }
}

void main() {
  test('loads the clients with their program and week', () async {
    final controller = CoachClientsController(
      LoadMyClients(_FakeClients(rows: const [
        CoachClient(
          id: 'u1',
          fullName: 'Mahmoud Ali',
          goal: 'build_muscle',
          programTitle: 'Hypertrophy 4 weeks',
          programWeek: 2,
          programWeeks: 4,
          sessionsThisWeek: 2,
        ),
      ])),
    );
    await controller.load();
    expect(controller.clients.single.fullName, 'Mahmoud Ali');
    expect(controller.clients.single.hasProgram, isTrue);
    expect(controller.clients.single.initial, 'M');
  });

  test('a client with no name has no initial to show', () {
    const client = CoachClient(id: 'u2');
    expect(client.initial, isNull);
    expect(client.hasProgram, isFalse);
  });

  test('a failed read is recorded', () async {
    final controller = CoachClientsController(
      LoadMyClients(_FakeClients(error: const AppException('denied', code: '42501'))),
    );
    await controller.load();
    expect(controller.clients, isEmpty);
    expect(controller.failure, isA<AppException>());
  });

  test('with no use case it reports demo', () async {
    final controller = CoachClientsController(null);
    expect(controller.isDemo, isTrue);
    await controller.load();
    expect(controller.busy, isFalse);
  });
}
