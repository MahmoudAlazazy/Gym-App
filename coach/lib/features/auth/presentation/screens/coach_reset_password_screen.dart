import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/coach_error_text.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/auth_surface.dart';
import '../../../../core/ui/widgets/brand_mark.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/reset_code.dart';
import '../session_cubit.dart';

/// The way back in for a coach who has lost his password.
///
/// Four steps in one screen: the address, the six digits from the mail, the new
/// password twice, then the confirmation. The code is checked on its own before a
/// password is asked for, so a wrong code costs one line rather than a form. The
/// mail carries digits and no link, and nothing here sends him to a browser.
class CoachResetPasswordScreen extends StatefulWidget {
  const CoachResetPasswordScreen({
    super.key,
    required this.session,
    this.initialEmail,
    this.handoff = const Duration(milliseconds: 800),
  });

  final SessionCubit session;
  final String? initialEmail;

  /// How long the confirmation stays up before the sign-in form returns.
  final Duration handoff;

  @override
  State<CoachResetPasswordScreen> createState() => _CoachResetPasswordScreenState();
}

class _CoachResetPasswordScreenState extends State<CoachResetPasswordScreen> {
  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail ?? '');
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  /// 0 the address, 1 the code, 2 the new password, 3 the confirmation.
  int _step = 0;
  bool _showPassword = false;
  String? _problem;
  String? _passwordProblem;
  String? _confirmProblem;

  /// A code already sitting on the clipboard when the code step opens, offered
  /// instead of leaving him to retype six digits from a mail app.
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
    final l = AppLocalizations.of(context);
    final email = _email.text.trim();
    setState(() => _problem = null);
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _problem = l.resetEnterEmail);
      return;
    }
    FocusScope.of(context).unfocus();
    final ok = await widget.session.requestPasswordReset(email);
    if (!mounted) return;
    if (!ok) {
      setState(() => _problem = l.resetEmailFailed);
      return;
    }
    setState(() => _step = 1);
    await _offerClipboardCode();
  }

  /// Offers a code he has just copied. Reading the clipboard is the only way to
  /// know it is there; the offer is a button, so nothing is filled behind his
  /// back.
  Future<void> _offerClipboardCode() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final code = normalizeResetCode(data?.text ?? '');
    if (!mounted || code.length != 6 || _code.text == code) return;
    setState(() => _clipboardCode = code);
  }

  /// The code step. The server is asked whether the digits are right before the
  /// screen asks for a password.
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

  /// The password step: both fields, checked here before anything is sent.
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

  /// A code the server refused still reads as a wrong code; a server that could
  /// not be reached says so, instead of blaming digits he typed correctly.
  String _codeProblem(AppLocalizations l, AppException failure) {
    final unreachable = failure.isNetwork ||
        failure.code == 'timeout' ||
        failure.code == 'unexpected' ||
        (failure.code?.startsWith('http_5') ?? false);
    return unreachable ? coachErrorText(l, failure) : l.resetCodeRejected;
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
          // start, not left: in Arabic the line starts at the right edge, and
          // a physical left padding leaves its first letter clipped there.
          padding: const EdgeInsetsDirectional.only(top: 6, start: 14),
          child: ScriptText(message,
              style: AppTypography.caption
                  .copyWith(fontSize: 11.5, color: AppColors.red)),
        );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final busy = widget.session.busy;
    final titles = [
      l.forgotTitle,
      l.resetCodeTitle,
      l.resetTitle,
      l.resetChangedTitle,
    ];
    final subtitles = [
      l.forgotBody,
      l.resetCodeBody,
      _email.text.trim(),
      _email.text.trim(),
    ];
    final actions = [l.sendCode, l.codeContinue, l.resetSavePassword, ''];
    final onAction = switch (_step) {
      0 => _sendCode,
      1 => _checkCode,
      2 => _savePassword,
      _ => null,
    };
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/auth_bg.jpg',
              fit: BoxFit.cover, alignment: Alignment.centerRight),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xA6050505),
                  Color(0xE6050505),
                  Color(0xE6050505),
                  Color(0xF2050505),
                ],
                stops: [0.0, 0.35, 0.72, 1.0],
              ),
            ),
          ),
          AuthSafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 26),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back,
                            size: 20, color: AppColors.textDim),
                        tooltip:
                            MaterialLocalizations.of(context).backButtonTooltip,
                      ),
                      const SizedBox(width: 4),
                      const BrandMark(size: 38),
                      const SizedBox(width: 12),
                      Text('FIT CLUB COACH',
                          style: AppTypography.caption.copyWith(
                              fontSize: 9.5,
                              letterSpacing: 3,
                              color: AppColors.red,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: box.maxHeight),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(titles[_step],
                                    style: AppTypography.screenTitleFor(
                                        Directionality.of(context))),
                                const SizedBox(height: 10),
                                // The script face paints taller than the box it
                                // measures, so the body gets a fixed height to
                                // paint into and the field below cannot land on
                                // the last line. The confirmation step has no
                                // body: its line belongs under the title.
                                if (_step < 3) ...[
                                  SizedBox(
                                    height: 78,
                                    width: double.infinity,
                                    child: Align(
                                      alignment: AlignmentDirectional.topStart,
                                      child: ScriptText(
                                        subtitles[_step],
                                        style: AppTypography.subtitle
                                            .copyWith(fontSize: 13, height: 1.6),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 30),
                                ] else ...[
                                  // The script title paints below its box, so
                                  // the confirmation line starts clear of the
                                  // title's descenders.
                                  const SizedBox(height: 34),
                                  ScriptText(l.resetChanged,
                                      textAlign: TextAlign.center,
                                      style: AppTypography.subtitle.copyWith(
                                          fontSize: 14,
                                          height: 1.6,
                                          color: AppColors.green)),
                                  const SizedBox(height: 24),
                                ],
                                // The address is an input on the first step and a
                                // statement in the subtitle after it, never both.
                                if (_step == 0)
                                  CoachField(
                                    label: l.emailLabel,
                                    controller: _email,
                                    icon: Icons.mail_outline,
                                    labelInside: true,
                                    keyboardType: TextInputType.emailAddress,
                                  ),
                                if (_step == 1)
                                  CoachField(
                                    label: l.resetCodeLabel,
                                    controller: _code,
                                    icon: Icons.pin_outlined,
                                    labelInside: true,
                                    keyboardType: TextInputType.number,
                                    autofillHints: const <String>[
                                      AutofillHints.oneTimeCode
                                    ],
                                    inputFormatters: resetCodeFormatters,
                                  ),
                                if (_step == 2) ...[
                                  CoachField(
                                    label: l.newPasswordLabel,
                                    controller: _password,
                                    icon: Icons.lock_outline,
                                    labelInside: true,
                                    suffix: _eye(),
                                    autofillHints: const <String>[
                                      AutofillHints.newPassword
                                    ],
                                  ),
                                  _fieldError(_passwordProblem),
                                  SizedBox(
                                    height: 34,
                                    width: double.infinity,
                                    child: Padding(
                                      padding: const EdgeInsetsDirectional.only(
                                          top: 6, start: 14),
                                      child: ScriptText(l.passwordRule,
                                          style: AppTypography.caption.copyWith(
                                              fontSize: 11,
                                              color: AppColors.textDim)),
                                    ),
                                  ),
                                  CoachField(
                                    label: l.confirmNewPasswordLabel,
                                    controller: _confirm,
                                    icon: Icons.lock_outline,
                                    labelInside: true,
                                    suffix: _eye(),
                                  ),
                                  _fieldError(_confirmProblem),
                                ],
                                const SizedBox(height: 24),
                                if (_step < 3)
                                  PrimaryButton(
                                    label: actions[_step],
                                    onPressed: busy ? null : onAction,
                                  ),

                                if (_problem != null) ...[
                                  const SizedBox(height: 12),
                                  ScriptText(_problem!,
                                      style: AppTypography.caption.copyWith(
                                          fontSize: 12,
                                          color: AppColors.red)),
                                ],
                                if (_clipboardCode != null && _step == 1) ...[
                                  const SizedBox(height: 4),
                                  SizedBox(
                                    height: 44,
                                    child: TextButton.icon(
                                      onPressed: busy
                                          ? null
                                          : () => setState(() {
                                                _code.text = _clipboardCode!;
                                                _problem = null;
                                              }),
                                      icon: const Icon(Icons.content_paste,
                                          size: 16, color: AppColors.textDim),
                                      label: ScriptText(l.pasteCode,
                                          style: AppTypography.caption.copyWith(
                                              fontSize: 12.5,
                                              color: AppColors.textDim)),
                                    ),
                                  ),
                                ],
                                if (_step > 0 && _step < 3) ...[
                                  const SizedBox(height: 4),
                                  SizedBox(
                                    height: 44,
                                    child: TextButton(
                                      onPressed: busy ? null : _sendCode,
                                      child: ScriptText(l.sendCode,
                                          style: AppTypography.caption.copyWith(
                                              fontSize: 12.5,
                                              decoration:
                                                  TextDecoration.underline,
                                              decorationColor:
                                                  AppColors.textDim,
                                              color: AppColors.textDim)),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
