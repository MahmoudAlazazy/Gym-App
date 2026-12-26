import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/auth_surface.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../auth/domain/reset_code.dart';
import '../verify_email_cubit.dart';

/// The last step of a coach registration: the six digits from the mail.
///
/// Until they are right, nothing exists on the server that could make this
/// address look taken: the signup waits in a pending row that expires on its
/// own, and the account is created only when the code is accepted.
class CoachVerifyEmailScreen extends StatefulWidget {
  const CoachVerifyEmailScreen({
    super.key,
    required this.email,
    required this.onVerify,
    required this.onResend,
    this.onSignIn,
  });

  final String email;

  /// Returns true when the code was accepted and the account now exists.
  final Future<bool> Function(String code) onVerify;
  final Future<void> Function() onResend;
  final VoidCallback? onSignIn;

  @override
  State<CoachVerifyEmailScreen> createState() => _CoachVerifyEmailScreenState();
}

class _CoachVerifyEmailScreenState extends State<CoachVerifyEmailScreen> {
  final _code = TextEditingController();
  late final VerifyEmailCubit _cubit = VerifyEmailCubit(verify: widget.onVerify);

  @override
  void initState() {
    super.initState();
    _offerClipboardCode();
  }

  @override
  void dispose() {
    _code.dispose();
    _cubit.close();
    super.dispose();
  }

  /// Offers a code already on the clipboard, so he does not retype it from the
  /// mail app. The offer is a button; nothing is filled behind his back.
  Future<void> _offerClipboardCode() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    _cubit.offerClipboardCode(data?.text, normalize: normalizeResetCode);
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    await _cubit.submit(
      _code.text,
      normalize: normalizeResetCode,
      notSixDigitsMessage: l.resetCodeLabel,
      rejectedMessage: l.verifyEmailRejected,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocBuilder<VerifyEmailCubit, VerifyEmailState>(
      bloc: _cubit,
      builder: (context, state) => _scaffold(l, state),
    );
  }

  Widget _scaffold(AppLocalizations l, VerifyEmailState state) {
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
                colors: [Color(0xB3050505), Color(0xCC050505), Color(0xE6050505)],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),
          AuthSafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: ConstrainedBox(
                  constraints:
                      BoxConstraints(minHeight: constraints.maxHeight - 48),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ScriptText(l.verifyEmailTitle,
                          textAlign: TextAlign.center,
                          style: AppTypography.title.copyWith(fontSize: 20)),
                      const SizedBox(height: 8),
                      ScriptText(l.verifyEmailBody,
                          textAlign: TextAlign.center,
                          style: AppTypography.subtitle.copyWith(
                              fontSize: 13,
                              height: 1.5,
                              color: AppColors.textSecondary)),
                      const SizedBox(height: 6),
                      ScriptText(widget.email,
                          textAlign: TextAlign.center,
                          style: AppTypography.caption.copyWith(
                              fontSize: 12, color: AppColors.textDim)),
                      const SizedBox(height: 20),
                      CoachField(
                        icon: Icons.pin_outlined,
                        label: l.resetCodeLabel,
                        controller: _code,
                        keyboardType: TextInputType.number,
                        autofillHints: const <String>[AutofillHints.oneTimeCode],
                        inputFormatters: resetCodeFormatters,
                      ),
                      if (state.clipboardCode != null) ...[
                        const SizedBox(height: 6),
                        TextButton.icon(
                          onPressed: state.busy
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
                      ],
                      if (state.problem != null) ...[
                        const SizedBox(height: 8),
                        ScriptText(state.problem!,
                            textAlign: TextAlign.center,
                            style: AppTypography.caption.copyWith(
                                fontSize: 12, color: AppColors.red)),
                      ],
                      const SizedBox(height: 18),
                      PrimaryButton(
                        label: l.verifyEmailAction,
                        onPressed: state.busy ? null : _submit,
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: state.busy ? null : widget.onResend,
                        child: ScriptText(l.resendCode,
                            style: AppTypography.caption.copyWith(
                                fontSize: 12.5,
                                color: AppColors.textSecondary)),
                      ),
                      TextButton(
                        onPressed: widget.onSignIn,
                        child: ScriptText(l.alreadyHaveAccount,
                            style: AppTypography.caption.copyWith(
                                fontSize: 12.5, color: AppColors.textSecondary)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
