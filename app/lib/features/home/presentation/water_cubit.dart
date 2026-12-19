import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/usecases/water_usecases.dart';
import '../domain/water_day.dart';

/// One value that means "leave this field as it is", so a copy can clear the
/// nullable fields.
const Object _keep = Object();

/// What the water card draws: today's day, whether it is being read or written,
/// and what went wrong.
class WaterState {
  const WaterState({
    this.day,
    this.failed = false,
    this.saving = false,
    this.isDemo = false,
  });

  final WaterDay? day;

  /// True when the read failed. The card says so and offers the retry.
  final bool failed;

  /// True while the count is being written, so a second tap waits its turn.
  final bool saving;

  final bool isDemo;

  WaterState copyWith({
    Object? day = _keep,
    bool? failed,
    bool? saving,
    bool? isDemo,
  }) =>
      WaterState(
        day: identical(day, _keep) ? this.day : day as WaterDay?,
        failed: failed ?? this.failed,
        saving: saving ?? this.saving,
        isDemo: isDemo ?? this.isDemo,
      );

  @override
  bool operator ==(Object other) =>
      other is WaterState &&
      identical(other.day, day) &&
      other.failed == failed &&
      other.saving == saving &&
      other.isDemo == isDemo;

  @override
  int get hashCode => Object.hash(day, failed, saving, isDemo);
}

/// The water card's state, and the two actions that change it. It calls use
/// cases and nothing else.
class WaterCubit extends Cubit<WaterState> {
  WaterCubit({this.read, this.setCups})
      : super(WaterState(isDemo: read == null));

  final ReadWaterDay? read;
  final SetWaterCups? setCups;

  /// One read per visit. A failed read keeps the day already on the card.
  Future<void> load() async {
    final useCase = read;
    if (useCase == null) return;
    final result = await useCase();
    if (isClosed) return;
    result.fold(
      (day) => emit(state.copyWith(day: day, failed: false)),
      (_) => emit(state.copyWith(failed: true)),
    );
  }

  /// One cup tapped. The card fills straight away, and the server's answer
  /// replaces the number; a write that fails puts the day back as it was, so a
  /// cup that was never saved does not sit on the screen looking drunk.
  Future<void> tap(int index) async {
    final useCase = setCups;
    final day = state.day;
    if (useCase == null || day == null || state.saving) return;
    final next = index + 1 <= day.cups ? index : index + 1;
    if (next == day.cups) return;
    emit(state.copyWith(day: day.withCups(next), saving: true, failed: false));
    final result = await useCase(next);
    if (isClosed) return;
    result.fold(
      (saved) => emit(state.copyWith(day: saved, saving: false)),
      (_) => emit(state.copyWith(day: day, saving: false, failed: true)),
    );
  }

  /// Writes the whole count and takes the server's answer as the number.
  Future<void> write(int cups) async {
    final useCase = setCups;
    if (useCase == null || state.saving) return;
    emit(state.copyWith(saving: true, failed: false));
    final result = await useCase(cups);
    if (isClosed) return;
    result.fold(
      (day) => emit(state.copyWith(day: day, saving: false)),
      (_) => emit(state.copyWith(saving: false, failed: true)),
    );
  }
}
