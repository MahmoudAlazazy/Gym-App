import 'package:flutter_bloc/flutter_bloc.dart';

/// The address and password on the first screen of registration.
///
/// The two fields stay with the widget; what is here is what they hold, so the
/// button that leaves the screen knows when the pair is worth sending on.
class AccountFormState {
  const AccountFormState({this.email = '', this.password = '', this.obscure = true});

  final String email;
  final String password;

  /// The password is hidden until he asks to see it.
  final bool obscure;

  /// An address has an @ in it and a password is long enough to be one.
  bool get ready => email.trim().contains('@') && password.length >= 8;

  AccountFormState copyWith({String? email, String? password, bool? obscure}) =>
      AccountFormState(
        email: email ?? this.email,
        password: password ?? this.password,
        obscure: obscure ?? this.obscure,
      );
}

class AccountFormCubit extends Cubit<AccountFormState> {
  AccountFormCubit() : super(const AccountFormState());

  void setEmail(String email) => emit(state.copyWith(email: email));

  void setPassword(String password) => emit(state.copyWith(password: password));

  void toggleObscure() => emit(state.copyWith(obscure: !state.obscure));
}
