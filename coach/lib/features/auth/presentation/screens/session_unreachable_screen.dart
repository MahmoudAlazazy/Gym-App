import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../session_controller.dart';

/// The stored session could not be read because the server did not answer.
///
/// This is deliberately not the sign-in screen: his token is still on the
/// device, and telling a signed-in coach to sign in again because a request
/// timed out reads as "your session ended" when nothing ended.
class SessionUnreachableScreen extends StatelessWidget {
  const SessionUnreachableScreen({super.key, required this.session});

  final SessionController session;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: LoadErrorState(
            title: l.sessionUnreachableTitle,
            message: l.sessionUnreachableBody,
            retryLabel: l.retry,
            onRetry: () => session.restore(),
          ),
        ),
      ),
    );
  }
}
