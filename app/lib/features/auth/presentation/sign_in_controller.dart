import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'auth_cubit.dart';

/// The way back in, as state: the address he typed, the password, the line that
/// says what went wrong, and whether a request is in flight.
///
/// It was seven setState calls on the screen. The screen listens now.
class SignInController extends ChangeNotifier {
  SignInController({required this.cubit, String? initialEmail}) {
    email.text = initialEmail ?? '';
  }

  final AuthCubit? cubit;

  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();

  /// What went wrong with the last attempt, in the page's language.
  String? problem;

  bool busy = false;

  /// True once a session exists.
  bool signedIn = false;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  /// Checks the two fields and signs in. The caller decides where to go when
  /// [signedIn] turns true.
  Future<void> submit(AppLocalizations t) async {
    _change(() => problem = null);
    final typedEmail = email.text.trim();
    if (!typedEmail.contains('@')) {
      _change(() => problem = t.enterValidEmail);
      return;
    }
    if (password.text.isEmpty) {
      _change(() => problem = t.enterPassword);
      return;
    }
    final controller = cubit;
    if (controller == null) {
      _change(() => problem = t.demoNothingSaved);
      return;
    }
    _change(() => busy = true);
    final ok =
        await controller.signIn(email: typedEmail, password: password.text);
    if (_disposed) return;
    _change(() => busy = false);
    if (!ok || controller.state.user == null) {
      final failure = controller.state.failure;
      _change(() => problem = failure?.message ?? t.signInFailed);
      return;
    }
    _change(() => signedIn = true);
  }
}
