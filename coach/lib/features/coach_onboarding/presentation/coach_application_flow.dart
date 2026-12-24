import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/error/coach_error_text.dart';
import '../../../core/services/document_picker.dart';
import '../../../core/ui/theme/app_colors.dart';
import '../../../core/ui/widgets/script_text.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/coach_application_repository.dart';
import '../domain/entities/coach_application.dart';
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
  late int _page = widget.repository.hasSession ? 1 : 0;
  String? _email;
  String? _password;
  bool _busy = false;

  /// The document he picked, still on the phone. It is uploaded on the last
  /// step, because uploading needs the session the account creation returns.
  StoredDocument? _document;

  /// The application that is waiting on the emailed code. It is submitted again,
  /// unchanged, once the code is accepted and the account exists.
  CoachApplication? _pendingApplication;

  void _go(int page) => setState(() => _page = page);

  /// Keeps what he typed and moves on. Nothing is sent anywhere yet.
  void _continue(String email, String password) {
    setState(() {
      _email = email;
      _password = password;
    });
    _go(1);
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
    _document = document;
    return document;
  }

  Future<void> _submit(CoachApplication application) async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      if (!widget.repository.hasSession) {
        final email = _email;
        final password = _password;
        if (email == null || password == null) {
          throw StateError('the account details are missing');
        }
        final signedIn = await widget.repository.createAccount(email: email, password: password);
        if (!mounted) return;
        if (!signedIn) {
          // Nothing exists on the server yet: the signup waits in a pending row
          // until the code from the mail is entered here. The application he
          // just filled in is kept in memory and sent after that.
          setState(() {
            _busy = false;
            _pendingApplication = application;
            _page = 3;
          });
          return;
        }
      }

      final document = _document;
      final bytes = document?.bytes;
      final extension = document?.extension;
      final chosen = application.verificationPath;
      if ((bytes == null || extension == null) &&
          chosen != null &&
          chosen.startsWith('pending://')) {
        // A local marker must never be stored as if it were a document on the
        // server.
        throw StateError('the document was not uploaded');
      }
      final path = bytes == null || extension == null
          ? chosen
          : await widget.repository.uploadDocument(bytes: bytes, extension: extension);

      await widget.repository.save(application.copyWith(verificationPath: path));
      await widget.repository.submit();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _page = 2;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      // The code says what happened; the sentence says what he can do. The
      // exception itself is never put on the screen.
      if (kDebugMode) debugPrint('coach application submit failed: $error');
      _toast(coachErrorText(l, error));
    }
  }

  /// The code from the mail. On success the account exists and the application
  /// that was waiting goes up, so the flow ends where it always did.
  Future<bool> _verifyCode(String code) async {
    final email = _email;
    final application = _pendingApplication;
    if (email == null || application == null) return false;
    setState(() => _busy = true);
    try {
      final ok = await widget.repository.verifyEmailCode(email: email, code: code);
      if (!mounted) return false;
      if (!ok) {
        setState(() => _busy = false);
        return false;
      }
      setState(() => _busy = false);
      _pendingApplication = null;
      await _submit(application);
      return true;
    } catch (error) {
      if (!mounted) return false;
      setState(() => _busy = false);
      if (kDebugMode) debugPrint('coach email verification failed: $error');
      _toast(coachErrorText(AppLocalizations.of(context), error));
      return false;
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: ScriptText(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        switch (_page) {
          0 => AccountScreen(
              onContinue: _continue,
              onSignIn: widget.onDone,
            ),
          1 => CoachRegistrationScreen(
              initial: widget.initial,
              initialStep: widget.initialStep,
              onSubmit: _submit,
              onPickDocument: _pickDocument,
              initialEmail: _email,
            ),
          3 => CoachVerifyEmailScreen(
              email: _email ?? '',
              onVerify: _verifyCode,
              onResend: () => widget.repository.resendVerificationCode(_email ?? ''),
              onSignIn: widget.onDone,
            ),
          _ => CoachRegistrationSuccessScreen(onGoToLogin: widget.onDone),
        },
        if (_busy)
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
