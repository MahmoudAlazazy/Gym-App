part of 'coach_reset_password_screen.dart';

extension _CoachResetPasswordScreenStateSections on _CoachResetPasswordScreenState {
  Future<void> _checkCode() async {
    final words = _words(AppLocalizations.of(context));
    FocusScope.of(context).unfocus();
    await _cubit.checkCode(normalizeResetCode(_code.text), words);
  }

  Future<void> _savePassword() async {
    final words = _words(AppLocalizations.of(context));
    FocusScope.of(context).unfocus();
    final outcome = await _cubit.savePassword(
      code: normalizeResetCode(_code.text),
      password: _password.text,
      confirm: _confirm.text,
      words: words,
    );
    if (!mounted || outcome != ResetOutcome.saved) return;
    await Future<void>.delayed(widget.handoff);
    if (!mounted) return;
    // Back to the sign-in form underneath, which still holds the address.
    unawaited(Navigator.of(context).maybePop());
  }
}
