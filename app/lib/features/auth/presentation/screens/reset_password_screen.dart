import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../onboarding/presentation/widgets/questionnaire_scaffold.dart';
import '../reset_code_formatters.dart';
import '../auth_cubit.dart';
import '../reset_password_controller.dart';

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
  late final ResetPasswordController _page = ResetPasswordController(
    cubit: widget.controller,
    initialEmail: widget.initialEmail,
  );

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    await _page.sendCode(AppLocalizations.of(context));
  }

  Future<void> _checkCode() async {
    await _page.checkCode(AppLocalizations.of(context));
  }

  Future<void> _savePassword() async {
    final ok = await _page.savePassword(AppLocalizations.of(context));
    if (!mounted || !ok) return;
    await Future<void>.delayed(widget.handoff);
    if (!mounted) return;
    widget.onFinished?.call(_page.email.text.trim());
  }

  Widget _eye() => GestureDetector(
        onTap: _page.togglePassword,
        child: Icon(
          _page.showPassword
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
    return ListenableBuilder(
      listenable: _page,
      builder: (context, _) => _pageView(context),
    );
  }

  Widget _pageView(BuildContext context) {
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
      _page.email.text.trim(),
      null,
    ];
    final actions = [t.sendCode, t.codeContinue, t.resetSavePassword, ''];
    final onAction = switch (_page.step) {
      0 => _sendCode,
      1 => _checkCode,
      2 => _savePassword,
      _ => null,
    };
    return QuestionnaireScaffold(
      showSteps: false,
      backdrop: 'assets/images/gym_bg.jpg',
      step: 1,
      title: titles[_page.step],
      subtitle: subtitles[_page.step],
      actionLabel: actions[_page.step],
      onAction: (_page.busy || _page.step == 3) ? null : onAction,
      showArrow: false,
      // Nothing is left to submit once the password has changed, so the
      // confirmation carries no button at all rather than a red empty one.
      showAction: _page.step < 3,
      subtitleWidget: _page.step == 3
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
          if (_page.problem != null) ...[
            const SizedBox(height: 4),
            Text(_page.problem!,
                textAlign: TextAlign.center,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.red)),
          ],
          if (_page.clipboardCode != null && _page.step == 1) ...[
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: _page.busy ? null : _page.pasteCode,
              icon: const Icon(Icons.content_paste, size: 16),
              label: Text(t.pasteCode,
                  style: AppTypography.label.copyWith(
                      fontSize: 12.5, color: AppColors.textSecondary)),
            ),
          ],
          if (_page.step > 0 && _page.step < 3) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: _page.busy ? null : _sendCode,
              child: Text(t.sendCode,
                  style: AppTypography.label
                      .copyWith(fontSize: 12.5, color: AppColors.red)),
            ),
          ],
        ],
      ),
      child: Column(
        children: [
          if (_page.step == 0) ...[
            QField(
              icon: Icons.mail_outline,
              hint: t.emailAddress,
              keyboard: TextInputType.emailAddress,
              controller: _page.email,
            ),
          ] else if (_page.step == 1) ...[
            QField(
              icon: Icons.pin_outlined,
              hint: t.codeWord,
              keyboard: TextInputType.number,
              controller: _page.code,
              autofillHints: const <String>[AutofillHints.oneTimeCode],
              inputFormatters: resetCodeFormatters,
            ),
          ] else if (_page.step == 2) ...[
            QField(
              icon: Icons.lock_outline,
              hint: t.newPasswordWord,
              obscure: !_page.showPassword,
              controller: _page.password,
              autofillHints: const <String>[AutofillHints.newPassword],
              trailing: _eye(),
            ),
            _fieldError(_page.passwordProblem),
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 4, start: 14),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(t.passwordRule,
                    style: AppTypography.caption
                        .copyWith(fontSize: 11, color: AppColors.textDim)),
              ),
            ),
            const SizedBox(height: 12),
            QField(
              icon: Icons.lock_outline,
              hint: t.confirmPassword,
              obscure: !_page.showPassword,
              controller: _page.confirm,
              trailing: _eye(),
            ),
            _fieldError(_page.confirmProblem),
          ],
        ],
      ),
    );
  }
}
