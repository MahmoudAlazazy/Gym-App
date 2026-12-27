import 'package:flutter_bloc/flutter_bloc.dart';

/// Which of the three slides the welcome is showing.
class OnboardingState {
  const OnboardingState({this.index = 0});

  final int index;

  OnboardingState copyWith({int? index}) => OnboardingState(index: index ?? this.index);
}

class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit({int initialPage = 0}) : super(OnboardingState(index: initialPage));

  void show(int index) => emit(state.copyWith(index: index));

  /// True on the last slide, where the button finishes instead of moving on.
  bool isLast(int count) => state.index >= count - 1;
}
