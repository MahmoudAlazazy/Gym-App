import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/coach_error_text.dart';
import '../../../core/services/document_picker.dart';
import '../../../core/ui/theme/app_colors.dart';
import '../../../core/ui/widgets/script_text.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/coach_application_repository.dart';
import '../domain/entities/coach_application.dart';
import 'coach_application_cubit.dart';
import 'screens/account_screen.dart';
import 'screens/coach_registration_screen.dart';
import 'screens/coach_registration_success_screen.dart';
import 'screens/coach_verify_email_screen.dart';

/// Registration, end to end: the entry screen, the account when there is none,
/// the three steps, and the success screen that sends him to sign-in.
///
/// The account is created on the last step, not the first: the address and
/// password wait in this widget while he fills the three steps and picks his
/// document, and only a finished application creates a user. A coach who closes
/// the app halfway leaves nothing behind on the server.
///
/// Nothing here makes anyone a coach. It writes the same `coach_applications`
/// row the client app wrote and asks the database to move it to pending;
/// approval is the admin's and the gate is unchanged.
class CoachApplicationFlow extends StatefulWidget {
  const CoachApplicationFlow({
    super.key,
    required this.repository,
    this.onDone,
    this.initial,
    this.initialStep = 0,
    this.pickDocument,
  });

  final CoachApplicationRepository repository;

  /// Where the success screen's one button goes: sign-in, because a pending
  /// coach has nothing to open yet.
  final VoidCallback? onDone;

  final CoachApplication? initial;
  final int initialStep;

  /// How a document is chosen. The app uses the system picker; a test hands in
  /// its own so the flow can be walked without a platform plugin.
  final Future<PickedDocument?> Function()? pickDocument;

  @override
  State<CoachApplicationFlow> createState() => _CoachApplicationFlowState();
}

class _CoachApplicationFlowState extends State<CoachApplicationFlow> {
  late final CoachApplicationCubit _cubit =
      CoachApplicationCubit(repository: widget.repository);

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<StoredDocument?> _pickDocument() async {
    final picker = widget.pickDocument;
    final picked = picker != null ? await picker() : await const DocumentPicker().pick();
    if (picked == null) return null;
    // The path is filled in when the upload happens; the screen only needs to
    // know that a document is there.
    final document = StoredDocument(
      path: 'pending://${picked.name}',
      name: picked.name,
      bytes: picked.bytes,
      extension: picked.extension,
    );
    _cubit.setDocument(document);
    return document;
  }

  Future<void> _submit(CoachApplication application) async {
    final l = AppLocalizations.of(context);
    final message = await _cubit.submit(
      application,
      errorText: (error) {
        if (kDebugMode) debugPrint('coach application submit failed: $error');
        return coachErrorText(l, error);
      },
    );
    if (!mounted || message == null) return;
    _toast(message);
  }

  /// The code from the mail. On success the account exists and the application
  /// that was waiting goes up, so the flow ends where it always did.
  Future<bool> _verifyCode(String code) async {
    final l = AppLocalizations.of(context);
    final outcome = await _cubit.verifyCode(
      code,
      errorText: (error) {
        if (kDebugMode) debugPrint('coach email verification failed: $error');
        return coachErrorText(l, error);
      },
    );
    if (!mounted) return outcome.accepted;
    if (outcome.message != null) _toast(outcome.message!);
    return outcome.accepted;
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: ScriptText(message)));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CoachApplicationCubit, CoachApplicationState>(
      bloc: _cubit,
      builder: (context, state) => _flow(state),
    );
  }

  Widget _flow(CoachApplicationState state) {
    return Stack(
      children: [
        switch (state.page) {
          0 => AccountScreen(
              onContinue: _cubit.continueWithAccount,
              onSignIn: widget.onDone,
            ),
          1 => CoachRegistrationScreen(
              initial: widget.initial,
              initialStep: widget.initialStep,
              onSubmit: _submit,
              onPickDocument: _pickDocument,
              initialEmail: state.email,
            ),
          3 => CoachVerifyEmailScreen(
              email: state.email ?? '',
              onVerify: _verifyCode,
              onResend: () => widget.repository.resendVerificationCode(state.email ?? ''),
              onSignIn: widget.onDone,
            ),
          _ => CoachRegistrationSuccessScreen(onGoToLogin: widget.onDone),
        },
        if (state.busy)
          const Positioned.fill(
            child: ColoredBox(
              color: Color(0xAA000000),
              child: Center(child: CircularProgressIndicator(color: AppColors.red)),
            ),
          ),
      ],
    );
  }
}
