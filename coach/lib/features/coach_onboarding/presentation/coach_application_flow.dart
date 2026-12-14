import 'package:flutter/material.dart';

import '../../../core/services/document_picker.dart';
import '../../../core/ui/theme/app_colors.dart';
import '../../../core/ui/widgets/script_text.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/coach_application_repository.dart';
import '../domain/entities/coach_application.dart';
import 'screens/account_screen.dart';
import 'screens/coach_registration_screen.dart';
import 'screens/coach_registration_success_screen.dart';

/// Registration, end to end: the entry screen, the account when there is none,
/// the three steps, and the success screen that sends him to sign-in.
///
/// Nothing here makes anyone a coach. It writes the same
/// `public.coach_applications` row the client app wrote and asks the database to
/// move it to pending; approval is the admin's and the gate is unchanged.
class CoachApplicationFlow extends StatefulWidget {
  const CoachApplicationFlow({
    super.key,
    required this.repository,
    this.onDone,
    this.initial,
    this.initialStep = 0,
  });

  final CoachApplicationRepository repository;

  /// Where the success screen's one button goes: sign-in, because a pending
  /// coach has nothing to open yet.
  final VoidCallback? onDone;

  final CoachApplication? initial;
  final int initialStep;

  @override
  State<CoachApplicationFlow> createState() => _CoachApplicationFlowState();
}

class _CoachApplicationFlowState extends State<CoachApplicationFlow> {
  late int _page = widget.repository.hasSession ? 1 : 0;
  String? _email;
  bool _busy = false;

  void _go(int page) => setState(() => _page = page);

  Future<void> _createAccount(String email, String password) async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final signedIn = await widget.repository.createAccount(email: email, password: password);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _email = email;
      });
      if (signedIn) {
        _go(1);
      } else {
        // The project wants the address confirmed first: say so, and stop here
        // rather than let him fill a form whose save would be refused.
        _toast(l.confirmEmailThenSignIn);
        widget.onDone?.call();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast('${l.saveFailed} ($error)');
    }
  }

  Future<StoredDocument?> _pickDocument() async {
    final picked = await const DocumentPicker().pick();
    if (picked == null) return null;
    final path = await widget.repository.uploadDocument(
      bytes: picked.bytes,
      extension: picked.extension,
    );
    return StoredDocument(
      path: path,
      name: picked.name,
      bytes: picked.bytes,
      extension: picked.extension,
    );
  }

  Future<void> _submit(CoachApplication application) async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await widget.repository.save(application);
      await widget.repository.submit();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _page = 2;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast('${l.saveFailed} ($error)');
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
              onCreate: _createAccount,
              onSignIn: widget.onDone,
            ),
          1 => CoachRegistrationScreen(
              initial: widget.initial,
              initialStep: widget.initialStep,
              onSubmit: _submit,
              onPickDocument: _pickDocument,
              initialEmail: _email,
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
