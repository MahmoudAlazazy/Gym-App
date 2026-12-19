import '../../../../core/result/result.dart';
import '../repositories/water_repository.dart';
import '../water_day.dart';

/// Today's water, read once per visit.
class ReadWaterDay {
  const ReadWaterDay(this._repository);

  final WaterRepository _repository;

  Future<Result<WaterDay>> call() => Result.guard(_repository.read);
}

/// The count after one cup, or one taken back. The server answers with the
/// number it stored, so the screen never adds up its own.
class SetWaterCups {
  const SetWaterCups(this._repository);

  final WaterRepository _repository;

  Future<Result<WaterDay>> call(int cups) =>
      Result.guard(() => _repository.setCups(cups));
}
