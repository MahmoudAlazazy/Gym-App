// The credits list, and what it does with a source that carries no notice.
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/credits/domain/entities/exercise_attribution.dart';
import 'package:gym_app/features/credits/domain/repositories/attribution_repository.dart';
import 'package:gym_app/features/credits/domain/usecases/load_attributions.dart';
import 'package:gym_app/features/credits/presentation/credits_cubit.dart';

class _FakeAttributions implements AttributionRepository {
  _FakeAttributions({this.rows = const [], this.error});

  final List<ExerciseAttribution> rows;
  final Object? error;

  @override
  Future<List<ExerciseAttribution>> attributions() async {
    if (error != null) throw error!;
    return rows;
  }
}

void main() {
  test('loads one row per source', () async {
    final controller = CreditsCubit(
      LoadAttributions(_FakeAttributions(rows: const [
        ExerciseAttribution(
          source: 'RepDB',
          licence: 'LICENSE-DATA.md v1.0',
          notice: 'Exercise data by RepDB (repdb.co)',
        ),
      ])),
    );
    await controller.load();
    expect(controller.state.attributions.single.source, 'RepDB');
    expect(controller.state.attributions.single.noticeMissing, isFalse);
  });

  test('a source with no notice is reported as missing one', () {
    const attribution = ExerciseAttribution(source: 'openGym', licence: 'AGPL');
    expect(attribution.noticeMissing, isTrue);
  });

  test('a failed read is recorded', () async {
    final controller = CreditsCubit(
      LoadAttributions(_FakeAttributions(
          error: const AppException('boom', code: 'backend'))),
    );
    await controller.load();
    expect(controller.state.attributions, isEmpty);
    expect(controller.state.failure, isA<AppException>());
  });
}
