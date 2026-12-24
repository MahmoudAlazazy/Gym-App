import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'auth_cubit.dart';
import '../domain/reset_code.dart';

/// The four steps of a password reset: the address, the six digits, the new
/// password twice, then the confirmation.
///
/// It was sixteen setState calls on the screen. The screen listens now and keeps
/// the handoff, which needs its own context.
class ResetPasswordController extends ChangeNotifier {
  ResetPasswordController({required this.cubit, String? initialEmail}) {
    email.text = initialEmail ?? '';
  }

  final AuthCubit? cubit;

  final TextEditingController email = TextEditingController();
  final TextEditingController code = TextEditingController();
  final TextEditingController password = TextEditingController();
  final TextEditingController confirm = TextEditingController();

  /// 0 the address, 1 the code, 2 the new password, 3 the confirmation.
  int step = 0;
  bool busy = false;
  bool showPassword = false;
  String? problem;
  String? passwordProblem;
  String? confirmProblem;

  /// A code already sitting on the clipboard when the code step opens, so the
  /// person is offered it instead of retyping six digits from a mail app.
  String? clipboardCode;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    email.dispose();
    code.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  void togglePassword() => _change(() => showPassword = !showPassword);

  /// Puts the offered code in the field. Nothing is filled in behind his back.
  void pasteCode() {
    final offered = clipboardCode;
    if (offered == null) return;
    _change(() {
      code.text = offered;
      problem = null;
    });
  }

  /// Step 0: asks for the mail. True moves the page on to the digits.
  Future<bool> sendCode(AppLocalizations t) async {
    _change(() => problem = null);
    final typed = email.text.trim();
    if (!typed.contains('@') || !typed.contains('.')) {
      _change(() => problem = t.enterValidEmail);
      return false;
    }
    final controller = cubit;
    if (controller == null) {
      _change(() => problem = t.demoNothingSaved);
      return false;
    }
    _change(() => busy = true);
    final ok = await controller.requestPasswordReset(typed);
    if (_disposed) return false;
    _change(() {
      busy = false;
      if (!ok) {
        final failure = controller.state.failure;
        problem = failure?.message ?? t.signInFailed;
      }
    });
    if (!ok) return false;
    _change(() => step = 1);
    await offerClipboardCode();
    return true;
  }

  /// Offers a code the person has just copied. Reading the clipboard is the only
  /// way to know it is there; the offer is a button, never a silent fill.
  Future<void> offerClipboardCode() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final found = normalizeResetCode(data?.text ?? '');
    if (_disposed || found.length != 6 || code.text == found) return;
    _change(() => clipboardCode = found);
  }

  /// Step 1: the server is asked whether the digits are right before the page
  /// asks for a password, so a wrong code costs one line, not a form.
  Future<bool> checkCode(AppLocalizations t) async {
    _change(() => problem = null);
    final typed = normalizeResetCode(code.text);
    if (typed.length != 6) {
      _change(() => problem = t.codeWord);
      return false;
    }
    final controller = cubit;
    if (controller == null) return false;
    _change(() => busy = true);
    final ok = await controller.verifyResetCode(typed);
    if (_disposed) return false;
    _change(() {
      busy = false;
      if (!ok) {
        final failure = controller.state.failure;
        problem = failure?.message ?? t.codeRejected;
      } else {
        step = 2;
      }
    });
    return ok;
  }

  /// Step 2: both fields, checked here before anything is sent. True means the
  /// password changed and the page can hand the address back.
  Future<bool> savePassword(AppLocalizations t) async {
    final typed = password.text;
    _change(() {
      passwordProblem = typed.length < 6 ? t.passwordTooShort : null;
      confirmProblem = confirm.text == typed ? null : t.passwordsDoNotMatch;
    });
    if (passwordProblem != null || confirmProblem != null) return false;

    final controller = cubit;
    if (controller == null) return false;
    _change(() => busy = true);
    final ok =
        await controller.resetPassword(normalizeResetCode(code.text), typed);
    if (_disposed) return false;
    _change(() {
      busy = false;
      if (ok) {
        step = 3;
      } else {
        final failure = controller.state.failure;
        problem = failure?.message ?? t.codeRejected;
      }
    });
    return ok;
  }
}
