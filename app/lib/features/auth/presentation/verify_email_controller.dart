import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'auth_cubit.dart';

/// The state behind the last step of a sign-up: the code he typed, the line
/// that says what went wrong, the line that says a new code is on its way, and
/// whether a request is in flight.
///
/// It used to be nine setState calls on the screen. The screen listens now, and
/// the words still come from the language table it is handed.
class VerifyEmailController extends ChangeNotifier {
  VerifyEmailController({required this.cubit});

  final AuthCubit? cubit;

  final TextEditingController code = TextEditingController();

  /// What went wrong with the last attempt, in the page's language.
  String? problem;

  /// What the last resend said, when it worked.
  String? notice;

  /// True while a request is in flight.
  bool busy = false;

  /// True once the code was accepted and a session exists.
  bool verified = false;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    code.dispose();
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  /// Checks the code and, when it is accepted, marks the page verified. The
  /// caller decides what to open.
  Future<void> submit(AppLocalizations t) async {
    _change(() {
      problem = null;
      notice = null;
    });
    final typed = code.text.trim();
    if (typed.length < 4) {
      _change(() => problem = t.codeWord);
      return;
    }
    final controller = cubit;
    if (controller == null) {
      _change(() => problem = t.demoNothingSaved);
      return;
    }
    _change(() => busy = true);
    final ok = await controller.verifyEmail(typed);
    if (_disposed) return;
    _change(() => busy = false);
    if (!ok || controller.state.user == null) {
      final failure = controller.state.failure;
      _change(() => problem = failure?.message ?? t.codeRejected);
      return;
    }
    _change(() => verified = true);
  }

  /// Asks for another code. The address is the one the sign-up is holding.
  Future<void> resend(AppLocalizations t) async {
    _change(() {
      problem = null;
      notice = null;
    });
    final controller = cubit;
    if (controller == null) return;
    _change(() => busy = true);
    final ok = await controller.resendVerification();
    if (_disposed) return;
    _change(() {
      busy = false;
      if (ok) {
        notice = t.codeSent;
      } else {
        problem = t.codeRejected;
      }
    });
  }
}
