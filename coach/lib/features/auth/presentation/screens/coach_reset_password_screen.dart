import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
import '../reset_password_cubit.dart';
import '../session_cubit.dart';

part 'coach_reset_password_screen_sections.dart';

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

  late final ResetPasswordCubit _cubit = ResetPasswordCubit(
    session: widget.session,
    busy: widget.session.stream.map((state) => state.busy),
  );

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    _cubit.close();
    super.dispose();
  }

  /// The lines a step can fail on, in the language the screen is speaking.
  ResetWords _words(AppLocalizations l) => ResetWords(
        enterEmail: l.resetEnterEmail,
        emailFailed: l.resetEmailFailed,
        codeLabel: l.resetCodeLabel,
        passwordTooShort: l.resetPasswordTooShort,
        passwordsDontMatch: l.passwordsDontMatch,
        problemFor: (failure) => _codeProblem(l, failure),
      );

  Future<void> _sendCode() async {
    final words = _words(AppLocalizations.of(context));
    FocusScope.of(context).unfocus();
    final outcome = await _cubit.sendCode(_email.text, words);
    if (!mounted || outcome != ResetOutcome.sent) return;
    await _offerClipboardCode();
  }

  /// Offers a code he has just copied. Reading the clipboard is the only way to
  /// know it is there; the offer is a button, so nothing is filled behind his
  /// back.
  Future<void> _offerClipboardCode() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted || _code.text == normalizeResetCode(data?.text ?? '')) return;
    _cubit.offerClipboardCode(data?.text, normalize: normalizeResetCode);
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

  Widget _eye(bool shown) => GestureDetector(
        onTap: _cubit.togglePassword,
        child: Icon(
          shown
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
    return BlocBuilder<ResetPasswordCubit, ResetPasswordState>(
      bloc: _cubit,
      builder: (context, state) => _scaffold(l, state),
    );
  }

  Widget _scaffold(AppLocalizations l, ResetPasswordState state) {
    final step = state.step.index;
    final busy = state.busy;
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
    final onAction = switch (step) {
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
                                Text(titles[step],
                                    style: AppTypography.screenTitleFor(
                                        Directionality.of(context))),
                                const SizedBox(height: 10),
                                // The script face paints taller than the box it
                                // measures, so the body gets a fixed height to
                                // paint into and the field below cannot land on
                                // the last line. The confirmation step has no
                                // body: its line belongs under the title.
                                if (step < 3) ...[
                                  SizedBox(
                                    height: 78,
                                    width: double.infinity,
                                    child: Align(
                                      alignment: AlignmentDirectional.topStart,
                                      child: ScriptText(
                                        subtitles[step],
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
                                if (step == 0)
                                  CoachField(
                                    label: l.emailLabel,
                                    controller: _email,
                                    icon: Icons.mail_outline,
                                    labelInside: true,
                                    keyboardType: TextInputType.emailAddress,
                                  ),
                                if (step == 1)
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
                                if (step == 2) ...[
                                  CoachField(
                                    label: l.newPasswordLabel,
                                    controller: _password,
                                    icon: Icons.lock_outline,
                                    labelInside: true,
                                    suffix: _eye(state.showPassword),
                                    autofillHints: const <String>[
                                      AutofillHints.newPassword
                                    ],
                                  ),
                                  _fieldError(state.passwordProblem),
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
                                    suffix: _eye(state.showPassword),
                                  ),
                                  _fieldError(state.confirmProblem),
                                ],
                                const SizedBox(height: 24),
                                if (step < 3)
                                  PrimaryButton(
                                    label: actions[step],
                                    onPressed: busy ? null : onAction,
                                  ),

                                if (state.problem != null) ...[
                                  const SizedBox(height: 12),
                                  ScriptText(state.problem!,
                                      style: AppTypography.caption.copyWith(
                                          fontSize: 12,
                                          color: AppColors.red)),
                                ],
                                if (state.clipboardCode != null && step == 1) ...[
                                  const SizedBox(height: 4),
                                  SizedBox(
                                    height: 44,
                                    child: TextButton.icon(
                                      onPressed: busy
                                          ? null
                                          : () {
                                              _code.text = state.clipboardCode!;
                                              _cubit.useClipboardCode();
                                            },
                                      icon: const Icon(Icons.content_paste,
                                          size: 16, color: AppColors.textDim),
                                      label: ScriptText(l.pasteCode,
                                          style: AppTypography.caption.copyWith(
                                              fontSize: 12.5,
                                              color: AppColors.textDim)),
                                    ),
                                  ),
                                ],
                                if (step > 0 && step < 3) ...[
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
