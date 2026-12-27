// The directory controller: what it loads, and what it does when loading fails.
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/coaches/domain/entities/coach.dart';
import 'package:gym_app/features/coaches/domain/repositories/coach_directory_repository.dart';
import 'package:gym_app/features/coaches/domain/usecases/load_coaches.dart';
import 'package:gym_app/features/coaches/presentation/coaches_cubit.dart';

class _FakeDirectory implements CoachDirectoryRepository {
  _FakeDirectory({this.rows = const [], this.error});

  final List<Coach> rows;
  final Object? error;
  String? lastQuery;
  String? lastSpecialty;

  @override
  Future<List<Coach>> listed(
      {String? query, String? specialty, int limit = 50}) async {
    lastQuery = query;
    lastSpecialty = specialty;
    if (error != null) throw error!;
    return rows;
  }

  @override
  Future<Coach?> byId(String id) async => null;
}

void main() {
  const coaches = [
    Coach(
        id: 'c1',
        headline: 'Strength and hypertrophy',
        specialty: 'Strength',
        rating: 4.9),
    Coach(
        id: 'c2',
        headline: 'Fat loss and conditioning',
        specialty: 'Fat loss',
        rating: 4.8),
  ];

  test('loads the listed coaches', () async {
    final controller =
        CoachesCubit(LoadCoaches(_FakeDirectory(rows: coaches)));
    await controller.load();
    expect(controller.state.coaches.length, 2);
    expect(controller.state.busy, isFalse);
    expect(controller.state.failure, isNull);
  });

  test('passes the search and the specialty filter to the use case', () async {
    final directory = _FakeDirectory(rows: coaches);
    final controller = CoachesCubit(LoadCoaches(directory));
    await controller.search('strength');
    expect(directory.lastQuery, 'strength');
    await controller.filter('Strength');
    expect(directory.lastSpecialty, 'Strength');
  });

  test('a failure is recorded and the list is left alone', () async {
    final controller = CoachesCubit(LoadCoaches(
        _FakeDirectory(error: const AppException('boom', code: '42501'))));
    await controller.load();
    expect(controller.state.coaches, isEmpty);
    expect(controller.state.failure, isA<AppException>());
    expect(controller.state.busy, isFalse);
  });

  test('with no backend it reports demo and loads nothing', () async {
    final controller = CoachesCubit(null);
    expect(controller.isDemo, isTrue);
    await controller.load();
    expect(controller.state.coaches, isEmpty);
    expect(controller.state.failure, isNull);
  });
}
