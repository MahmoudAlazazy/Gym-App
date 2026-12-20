import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../onboarding/presentation/widgets/questionnaire_scaffold.dart';
import '../../domain/reset_code.dart';
import '../reset_code_formatters.dart';
import '../auth_cubit.dart';

/// The way back in when the password is gone.
///
/// Four steps, in this order: the address, the six digits from the mail, the new
/// password twice, then the confirmation. The code is checked on its own before a
/// password is asked for, so a wrong or expired code is refused while the code is
/// still on screen. Nothing here opens a browser: the mail carries digits, and
/// this screen is where they are used.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    super.key,
    this.controller,
    this.onFinished,
    this.initialEmail,
    this.handoff = const Duration(milliseconds: 800),
  });

  final AuthCubit? controller;

  /// Called with the address once the password is changed, so the app can open
  /// the sign-in form with it already filled in.
  final void Function(String email)? onFinished;

  final String? initialEmail;

  /// How long the confirmation stays up before the sign-in form opens. A test
  /// sets it to zero; a person needs it long enough to read one line.
  final Duration handoff;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail ?? '');
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  /// 0 the address, 1 the code, 2 the new password, 3 the confirmation.
  int _step = 0;
  bool _busy = false;
  bool _showPassword = false;
  String? _problem;
  String? _passwordProblem;
  String? _confirmProblem;

  /// A code already sitting on the clipboard when the code step opens, so the
  /// person is offered it instead of retyping six digits from a mail app.
  String? _clipboardCode;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final t = AppLocalizations.of(context);
    setState(() => _problem = null);
    final email = _email.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _problem = t.enterValidEmail);
      return;
    }
    final controller = widget.controller;
    if (controller == null) {
      setState(() => _problem = t.demoNothingSaved);
      return;
    }
    setState(() => _busy = true);
    final ok = await controller.requestPasswordReset(email);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!ok) {
        final failure = controller.state.failure;
        _problem = failure?.message ?? t.signInFailed;
      }
    });
    if (!ok) return;
    setState(() => _step = 1);
    await _offerClipboardCode();
  }

  /// Offers a code the person has just copied, without touching the field
  /// himself. Reading the clipboard is the only way to know it is there; the
  /// offer is a button, so nothing is filled in behind his back.
  Future<void> _offerClipboardCode() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final code = normalizeResetCode(data?.text ?? '');
    if (!mounted || code.length != 6 || _code.text == code) return;
    setState(() => _clipboardCode = code);
  }

  /// The code step. The server is asked whether the digits are right before the
  /// screen asks for a password, so a wrong code costs one line, not a form.
  Future<void> _checkCode() async {
    final t = AppLocalizations.of(context);
    setState(() => _problem = null);
    final code = normalizeResetCode(_code.text);
    if (code.length != 6) {
      setState(() => _problem = t.codeWord);
      return;
    }
    final controller = widget.controller;
    if (controller == null) return;
    setState(() => _busy = true);
    final ok = await controller.verifyResetCode(code);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!ok) {
        final failure = controller.state.failure;
        _problem = failure?.message ?? t.codeRejected;
      } else {
        _step = 2;
      }
    });
  }

  /// The password step: both fields, checked here before anything is sent.
  Future<void> _savePassword() async {
    final t = AppLocalizations.of(context);
    final password = _password.text;
    setState(() {
      _passwordProblem = password.length < 6 ? t.passwordTooShort : null;
      _confirmProblem =
          _confirm.text == password ? null : t.passwordsDontMatch;
    });
    if (_passwordProblem != null || _confirmProblem != null) return;

    final controller = widget.controller;
    if (controller == null) return;
    setState(() => _busy = true);
    final ok = await controller.resetPassword(
        normalizeResetCode(_code.text), password);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) {
        _step = 3;
      } else {
        final failure = controller.state.failure;
        _problem = failure?.message ?? t.codeRejected;
      }
    });
    if (!ok) return;
    await Future<void>.delayed(widget.handoff);
    if (!mounted) return;
    widget.onFinished?.call(_email.text.trim());
  }

  Widget _eye() => GestureDetector(
        onTap: () => setState(() => _showPassword = !_showPassword),
        child: Icon(
          _showPassword
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          size: 18,
          color: AppColors.textDim,
        ),
      );

  Widget _fieldError(String? message) => message == null
      ? const SizedBox.shrink()
      : Padding(
          // start, not left: in Arabic the line starts at the right edge,
          // and a physical left padding leaves its first letter clipped there.
          padding: const EdgeInsetsDirectional.only(top: 6, start: 14),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(message,
                style: AppTypography.caption
                    .copyWith(fontSize: 11.5, color: AppColors.red)),
          ),
        );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // The confirmation is its own state: it says the password changed, so it
    // takes its own title and its own line, not the ask for a new password.
    final titles = [
      t.forgotTitle,
      t.resetCodeTitle,
      t.resetTitle,
      t.resetChangedTitle,
    ];
    final subtitles = <String?>[
      t.forgotBody,
      t.resetCodeBody,
      _email.text.trim(),
      null,
    ];
    final actions = [t.sendCode, t.codeContinue, t.resetSavePassword, ''];
    final onAction = switch (_step) {
      0 => _sendCode,
      1 => _checkCode,
      2 => _savePassword,
      _ => null,
    };
    return QuestionnaireScaffold(
      showSteps: false,
      backdrop: 'assets/images/gym_bg.jpg',
      step: 1,
      title: titles[_step],
      subtitle: subtitles[_step],
      actionLabel: actions[_step],
      onAction: (_busy || _step == 3) ? null : onAction,
      showArrow: false,
      // Nothing is left to submit once the password has changed, so the
      // confirmation carries no button at all rather than a red empty one.
      showAction: _step < 3,
      subtitleWidget: _step == 3
          ? Padding(
              // Clear of the title's descenders, which sit lower than the
              // box the title measures.
              padding: const EdgeInsets.only(top: 6),
              child: Text(t.resetChanged,
                  textAlign: TextAlign.center,
                  style: AppTypography.subtitle
                      .copyWith(fontSize: 13, color: AppColors.green)),
            )
          : null,
      footer: Column(
        children: [
          if (_problem != null) ...[
            const SizedBox(height: 4),
            Text(_problem!,
                textAlign: TextAlign.center,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.red)),
          ],
          if (_clipboardCode != null && _step == 1) ...[
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _code.text = _clipboardCode!;
                        _problem = null;
                      }),
              icon: const Icon(Icons.content_paste, size: 16),
              label: Text(t.pasteCode,
                  style: AppTypography.label.copyWith(
                      fontSize: 12.5, color: AppColors.textSecondary)),
            ),
          ],
          if (_step > 0 && _step < 3) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: _busy ? null : _sendCode,
              child: Text(t.sendCode,
                  style: AppTypography.label
                      .copyWith(fontSize: 12.5, color: AppColors.red)),
            ),
          ],
        ],
      ),
      child: Column(
        children: [
          if (_step == 0) ...[
            QField(
              icon: Icons.mail_outline,
              hint: t.emailAddress,
              keyboard: TextInputType.emailAddress,
              controller: _email,
            ),
          ] else if (_step == 1) ...[
            QField(
              icon: Icons.pin_outlined,
              hint: t.codeWord,
              keyboard: TextInputType.number,
              controller: _code,
              autofillHints: const <String>[AutofillHints.oneTimeCode],
              inputFormatters: resetCodeFormatters,
            ),
          ] else if (_step == 2) ...[
            QField(
              icon: Icons.lock_outline,
              hint: t.newPasswordWord,
              obscure: !_showPassword,
              controller: _password,
              autofillHints: const <String>[AutofillHints.newPassword],
              trailing: _eye(),
            ),
            _fieldError(_passwordProblem),
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 4, start: 14),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(t.passwordRule,
                    style: AppTypography.caption.copyWith(
                        fontSize: 11,
                        color: AppColors.textDim)),
              ),
            ),
            const SizedBox(height: 12),
            QField(
              icon: Icons.lock_outline,
              hint: t.confirmPassword,
              obscure: !_showPassword,
              controller: _confirm,
              trailing: _eye(),
            ),
            _fieldError(_confirmProblem),
          ],
        ],
      ),
    );
  }
}
