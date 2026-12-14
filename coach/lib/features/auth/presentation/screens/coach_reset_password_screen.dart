import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/auth_surface.dart';
import '../../../../core/ui/widgets/brand_mark.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../session_controller.dart';

/// The way back in for a coach who has lost his password.
///
/// One screen, two steps: the email, then the code with a new password. A code
/// that is wrong or expired says so and keeps the resend in reach. A successful
/// reset signs him in, so he lands in the app rather than back at a login form
/// with nothing said.
class CoachResetPasswordScreen extends StatefulWidget {
  const CoachResetPasswordScreen({
    super.key,
    required this.session,
    this.initialEmail,
    this.handoff = const Duration(milliseconds: 800),
  });

  final SessionController session;
  final String? initialEmail;

  /// How long the confirmation stays up before the app opens.
  final Duration handoff;

  @override
  State<CoachResetPasswordScreen> createState() => _CoachResetPasswordScreenState();
}

class _CoachResetPasswordScreenState extends State<CoachResetPasswordScreen> {
  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail ?? '');
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;
  bool _done = false;
  String? _problem;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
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
    setState(() {
      _codeSent = ok;
      _problem = ok ? null : l.resetEmailFailed;
    });
  }

  Future<void> _reset() async {
    final l = AppLocalizations.of(context);
    setState(() => _problem = null);
    if (_code.text.trim().length < 4) {
      setState(() => _problem = l.resetCodeLabel);
      return;
    }
    if (_password.text.length < 6) {
      setState(() => _problem = l.resetPasswordTooShort);
      return;
    }
    FocusScope.of(context).unfocus();
    final ok = await widget.session.resetPassword(
      code: _code.text.trim(),
      newPassword: _password.text,
    );
    if (!mounted) return;
    if (!ok) {
      setState(() => _problem = l.resetCodeRejected);
      return;
    }
    setState(() => _done = true);
    // The gate under this route opens on the signed-in stage; the wait is only
    // long enough for the confirmation to be read.
    await Future<void>.delayed(widget.handoff);
    if (!mounted) return;
    unawaited(Navigator.of(context).maybePop());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final busy = widget.session.busy;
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
                        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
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
                                Text(_codeSent ? l.resetTitle : l.forgotTitle,
                                    style: AppTypography.screenTitleFor(
                                        Directionality.of(context))),
                                const SizedBox(height: 10),
                                ScriptText(
                                  _codeSent ? _email.text.trim() : l.forgotBody,
                                  style: AppTypography.subtitle
                                      .copyWith(fontSize: 13, height: 1.5),
                                ),
                                const SizedBox(height: 26),
                                // The address is an input on the first step and a
                                // statement in the subtitle on the second, never
                                // both at once.
                                if (!_codeSent)
                                  CoachField(
                                    label: l.emailLabel,
                                    controller: _email,
                                    icon: Icons.mail_outline,
                                    labelInside: true,
                                    keyboardType: TextInputType.emailAddress,
                                  ),
                                if (_codeSent) ...[
                                  const SizedBox(height: 12),
                                  CoachField(
                                    label: l.resetCodeLabel,
                                    controller: _code,
                                    icon: Icons.pin_outlined,
                                    labelInside: true,
                                    keyboardType: TextInputType.number,
                                  ),
                                  const SizedBox(height: 12),
                                  CoachField(
                                    label: l.newPasswordLabel,
                                    controller: _password,
                                    icon: Icons.lock_outline,
                                    labelInside: true,
                                    onChanged: (_) {},
                                  ),
                                ],
                                const SizedBox(height: 24),
                                PrimaryButton(
                                  label: _codeSent ? l.resetAction : l.sendCode,
                                  onPressed: (busy || _done)
                                      ? null
                                      : (_codeSent ? _reset : _sendCode),
                                ),
                                if (_done) ...[
                                  const SizedBox(height: 12),
                                  ScriptText(l.resetDone,
                                      style: AppTypography.caption.copyWith(
                                          fontSize: 12, color: AppColors.green)),
                                ],
                                if (_problem != null) ...[
                                  const SizedBox(height: 12),
                                  ScriptText(_problem!,
                                      style: AppTypography.caption.copyWith(
                                          fontSize: 12, color: AppColors.red)),
                                ],
                                if (_codeSent && !_done) ...[
                                  const SizedBox(height: 4),
                                  SizedBox(
                                    height: 44,
                                    child: TextButton(
                                      onPressed: busy ? null : _sendCode,
                                      child: ScriptText(l.sendCode,
                                          style: AppTypography.caption.copyWith(
                                              fontSize: 12.5,
                                              decoration: TextDecoration.underline,
                                              decorationColor: AppColors.textDim,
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
