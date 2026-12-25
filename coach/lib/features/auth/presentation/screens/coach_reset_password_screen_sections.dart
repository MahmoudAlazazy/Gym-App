part of 'coach_reset_password_screen.dart';

extension _CoachResetPasswordScreenStateSections on _CoachResetPasswordScreenState {
  Future<void> _checkCode() async {
    final l = AppLocalizations.of(context);
    setState(() => _problem = null);
    final code = normalizeResetCode(_code.text);
    if (code.length != 6) {
      setState(() => _problem = l.resetCodeLabel);
      return;
    }
    FocusScope.of(context).unfocus();
    final failure = await widget.session.verifyResetCode(code);
    if (!mounted) return;
    setState(() {
      if (failure == null) {
        _step = 2;
      } else {
        _problem = _codeProblem(l, failure);
      }
    });
  }

  Future<void> _savePassword() async {
    final l = AppLocalizations.of(context);
    final password = _password.text;
    setState(() {
      _passwordProblem =
          password.length < 6 ? l.resetPasswordTooShort : null;
      _confirmProblem =
          _confirm.text == password ? null : l.passwordsDontMatch;
    });
    if (_passwordProblem != null || _confirmProblem != null) return;

    FocusScope.of(context).unfocus();
    final failure = await widget.session.resetPassword(
      code: normalizeResetCode(_code.text),
      newPassword: password,
    );
    if (!mounted) return;
    if (failure != null) {
      setState(() => _problem = _codeProblem(l, failure));
      return;
    }
    setState(() => _step = 3);
    await Future<void>.delayed(widget.handoff);
    if (!mounted) return;
    // Back to the sign-in form underneath, which still holds the address.
    unawaited(Navigator.of(context).maybePop());
  }
}
