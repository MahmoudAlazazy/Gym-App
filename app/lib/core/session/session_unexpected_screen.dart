import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../l10n/generated/app_localizations.dart';
import '../ui/navigation/app_routes.dart';
import '../ui/theme/app_colors.dart';
import '../ui/widgets/load_states.dart';

/// The app asked the server who this is and could not use the answer.
///
/// This is not a missing database file: the app has no way to know that, and the
/// screen that said so named a SQL file that no longer exists in the project. It
/// is not an unreachable server either, since an answer did arrive. It is the
/// app's own "something went wrong on our side", with the same retry the other
/// failure screens offer: the retry runs the splash's decision again.
class SessionUnexpectedScreen extends StatelessWidget {
  const SessionUnexpectedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: LoadErrorState(
            title: l.loadServerTitle,
            message: l.loadServerBody,
            retryLabel: l.retry,
            onRetry: () => context.go(AppRoutes.splash),
          ),
        ),
      ),
    );
  }
}
