import 'package:flutter_bloc/flutter_bloc.dart';

/// The plan being written, as far as the save button is concerned: its name, its
/// price, how long it runs for, and whether it is being retired.
///
/// The six text fields stay with the widget; what is here is what the button at
/// the bottom asks before it lights up.
class PlanFormState {
  const PlanFormState({
    this.name = '',
    this.price = '',
    this.interval = 1,
    this.retired = false,
  });

  final String name;
  final String price;
  final int interval;
  final bool retired;

  PlanFormState copyWith({
    String? name,
    String? price,
    int? interval,
    bool? retired,
  }) =>
      PlanFormState(
        name: name ?? this.name,
        price: price ?? this.price,
        interval: interval ?? this.interval,
        retired: retired ?? this.retired,
      );
}

class PlanFormCubit extends Cubit<PlanFormState> {
  PlanFormCubit({String name = '', String price = '', int interval = 1})
      : super(PlanFormState(name: name, price: price, interval: interval));

  void setName(String name) => emit(state.copyWith(name: name));

  void setPrice(String price) => emit(state.copyWith(price: price));

  void setInterval(int months) => emit(state.copyWith(interval: months));

  void retiring(bool retiring) => emit(state.copyWith(retired: retiring));

  /// A plan needs a name of at least two letters and a price that reads as a
  /// number; zero is a real answer, a free plan.
  bool canSave({required bool busy}) {
    if (busy || state.retired) return false;
    if (state.name.trim().length < 2) return false;
    final price = int.tryParse(state.price.trim());
    return price != null && price >= 0;
  }
}
