import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/exercise_attribution.dart';
import '../domain/usecases/load_attributions.dart';

/// The credits list, as one immutable value: the rows, and why they are not
/// there when they are not.
class CreditsState {
  const CreditsState({
    this.attributions = const [],
    this.busy = false,
    this.failure,
  });

  const CreditsState.initial() : this();

  final List<ExerciseAttribution> attributions;
  final bool busy;
  final Object? failure;
}

/// Reads the notices that have to travel with the exercise data.
class CreditsCubit extends Cubit<CreditsState> {
  CreditsCubit(this._load) : super(const CreditsState.initial());

  final LoadAttributions? _load;

  bool get isDemo => _load == null;

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    emit(CreditsState(attributions: state.attributions, busy: true));
    try {
      emit(CreditsState(attributions: await useCase()));
    } catch (e) {
      emit(CreditsState(attributions: state.attributions, failure: e));
    }
  }
}
