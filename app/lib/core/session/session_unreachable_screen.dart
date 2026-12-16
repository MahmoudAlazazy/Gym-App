import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../ui/navigation/app_routes.dart';
import '../ui/theme/app_colors.dart';
import '../ui/widgets/load_states.dart';

/// The app could not ask the server where to open.
///
/// The splash decides the destination from the account on the server. When the
/// request times out or never leaves, nothing is known: not the session, not the
/// schema. This screen says exactly that, and the retry runs the same decision
/// again from the splash, so a client with a good token is never shown a sign-in
/// form because a request was slow.
class SessionUnreachableScreen extends StatelessWidget {
  const SessionUnreachableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: LoadErrorState(
            title: l.loadSlowTitle,
            message: l.loadSlowBody,
            retryLabel: l.retry,
            onRetry: () => Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.splash,
              (_) => false,
            ),
          ),
        ),
      ),
    );
  }
}
