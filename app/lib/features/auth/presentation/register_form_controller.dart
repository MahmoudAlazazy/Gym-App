import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'auth_cubit.dart';

/// The form behind "Create Your Account": the four fields, whether the password
/// is showing, and the two lines that say what is wrong or what cannot happen.
///
/// It was seven setState calls on the screen. The screen listens now. The form
/// still creates nothing: a valid one hands the details back to the caller.
class RegisterFormController extends ChangeNotifier {
  RegisterFormController({
    required this.cubit,
    String? initialEmail,
    String? initialName,
  }) {
    name.text = initialName ?? '';
    email.text = initialEmail ?? '';
  }

  final AuthCubit? cubit;

  final TextEditingController name = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();
  final TextEditingController confirm = TextEditingController();

  /// True while the password fields show what was typed.
  bool showPassword = false;

  String? problem;
  String? notice;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    name.dispose();
    email.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  void togglePassword() => _change(() => showPassword = !showPassword);

  /// Checks the form. A valid one returns the three details and creates
  /// nothing; an invalid one leaves a line and returns null.
  ({String name, String email, String password})? submit(AppLocalizations t) {
    _change(() {
      problem = null;
      notice = null;
    });

    final typedName = name.text.trim();
    final typedEmail = email.text.trim();
    if (typedName.isEmpty) {
      _change(() => problem = t.enterYourName);
      return null;
    }
    if (!typedEmail.contains('@') || !typedEmail.contains('.')) {
      _change(() => problem = t.enterValidEmail);
      return null;
    }
    if (password.text.length < 8) {
      _change(() => problem = t.passwordTooShort);
      return null;
    }
    if (password.text != confirm.text) {
      _change(() => problem = t.passwordsDoNotMatch);
      return null;
    }

    final controller = cubit;
    if (controller == null || !controller.state.canSignUp) {
      // No backend in this build: nothing can be created at the end either, and
      // the screen says so instead of letting the flow finish into nothing.
      _change(() => notice = t.signUpNoBackend);
      return null;
    }

    return (name: typedName, email: typedEmail, password: password.text);
  }
}
