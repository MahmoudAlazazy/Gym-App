import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../onboarding/presentation/widgets/questionnaire_scaffold.dart';
import '../auth_controller.dart';

/// The last step of a sign-up: the six-digit code the API emailed.
///
/// The account does not exist until this succeeds, which is the whole point of
/// the flow: a typed address nobody can read does not create anything. On
/// success a session exists and [onVerified] lets the caller open the app.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key, this.controller, this.onVerified});

  final AuthController? controller;

  /// Called once the code was accepted and a session exists.
  final VoidCallback? onVerified;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _code = TextEditingController();
  String? _problem;
  String? _notice;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final t = AppLocalizations.of(context);
    setState(() {
      _problem = null;
      _notice = null;
    });
    final code = _code.text.trim();
    if (code.length < 4) {
      setState(() => _problem = t.codeWord);
      return;
    }
    final controller = widget.controller;
    if (controller == null) {
      setState(() => _problem = t.demoNothingSaved);
      return;
    }
    setState(() => _busy = true);
    final ok = await controller.verifyEmail(code);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok || controller.user == null) {
      final failure = controller.failure;
      setState(() => _problem =
          failure is AppException ? failure.message : t.codeRejected);
      return;
    }
    widget.onVerified?.call();
  }

  Future<void> _resend() async {
    final t = AppLocalizations.of(context);
    setState(() {
      _problem = null;
      _notice = null;
    });
    final controller = widget.controller;
    if (controller == null) return;
    setState(() => _busy = true);
    final ok = await controller.resendVerification();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) {
        _notice = t.codeSent;
      } else {
        _problem = t.codeRejected;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final email = widget.controller?.pendingEmail;
    return QuestionnaireScaffold(
      showSteps: false,
      backdrop: 'assets/images/gym_bg.jpg',
      step: 1,
      title: t.verifyEmailTitle,
      subtitle:
          email == null ? t.verifyEmailBody : '${t.verifyEmailBody}\n$email',
      actionLabel: t.verifyAction,
      onAction: _busy ? null : _submit,
      showArrow: false,
      footer: Column(
        children: [
          if (_notice != null) ...[
            const SizedBox(height: 4),
            Text(_notice!,
                textAlign: TextAlign.center,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.green)),
          ],
          if (_problem != null) ...[
            const SizedBox(height: 4),
            Text(_problem!,
                textAlign: TextAlign.center,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.red)),
          ],
          const SizedBox(height: 6),
          TextButton(
            onPressed: _busy ? null : _resend,
            child: Text(t.resendCode,
                style: AppTypography.label
                    .copyWith(fontSize: 12.5, color: AppColors.red)),
          ),
        ],
      ),
      child: Column(
        children: [
          QField(
            icon: Icons.password_outlined,
            hint: t.codeWord,
            keyboard: TextInputType.number,
            controller: _code,
          ),
        ],
      ),
    );
  }
}
