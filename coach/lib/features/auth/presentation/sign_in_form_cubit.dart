import 'package:flutter_bloc/flutter_bloc.dart';

/// The sign-in form's one switch: whether the password is on show.
///
/// The two fields stay with the widget; the eye is the only thing the screen had
/// to redraw for.
class SignInFormState {
  const SignInFormState({this.obscure = true});

  final bool obscure;

  SignInFormState copyWith({bool? obscure}) => SignInFormState(obscure: obscure ?? this.obscure);
}

class SignInFormCubit extends Cubit<SignInFormState> {
  SignInFormCubit() : super(const SignInFormState());

  void toggleObscure() => emit(state.copyWith(obscure: !state.obscure));
}
