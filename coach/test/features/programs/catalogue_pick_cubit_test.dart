import 'package:fit_club_coach/features/catalogue/data/catalogue_repository.dart';
import 'package:fit_club_coach/features/catalogue/domain/catalogue_exercise.dart';
import 'package:fit_club_coach/features/programs/presentation/catalogue_picker_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repository implements CatalogueRepository {
  _Repository({this.fails = false});

  bool fails;
  String? asked;

  @override
  Future<CataloguePage> loadExercises({
    String query = '',
    int limit = 40,
    String? bodyPart,
    int offset = 0,
  }) async {
    asked = query;
    if (fails) throw StateError('down');
    return const CataloguePage(
      items: [CatalogueExercise(id: 'e1', name: 'Squat')],
      total: 1,
    );
  }
}

const _squat = CatalogueExercise(id: 'e1', name: 'Squat');

void main() {
  test('opens loading with nothing ticked', () async {
    final cubit = CataloguePickCubit(repository: _Repository());
    expect(cubit.state.loading, isTrue);
    expect(cubit.state.selected, isEmpty);
    expect(cubit.state.chosen, isEmpty);
    await cubit.close();
  });

  test('a load fills the page it asked for', () async {
    final repository = _Repository();
    final cubit = CataloguePickCubit(repository: repository);
    await cubit.load('squat', errorText: (e) => '$e');
    expect(repository.asked, 'squat');
    expect(cubit.state.items.single.name, 'Squat');
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.error, isNull);
    await cubit.close();
  });

  test('a catalogue that did not load says so in the screen words', () async {
    final cubit = CataloguePickCubit(repository: _Repository(fails: true));
    await cubit.load('', errorText: (error) => 'the catalogue did not load');
    expect(cubit.state.error, 'the catalogue did not load');
    expect(cubit.state.loading, isFalse);
    await cubit.close();
  });

  test('ticking an exercise keeps the row, unticking drops it', () async {
    final cubit = CataloguePickCubit(repository: _Repository());
    cubit.toggle(_squat);
    expect(cubit.state.selected, {'e1'});
    expect(cubit.state.chosen['e1']?.name, 'Squat');
    cubit.toggle(_squat);
    expect(cubit.state.selected, isEmpty);
    expect(cubit.state.chosen, isEmpty);
    await cubit.close();
  });
}
