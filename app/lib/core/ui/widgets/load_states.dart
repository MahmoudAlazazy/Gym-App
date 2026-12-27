import 'package:flutter/material.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'script_text.dart';

/// A read that failed, said plainly, with the one action that can fix it.
///
/// This exists so a failure can never be mistaken for an empty list: an empty
/// list means the server said "nothing", and a failure means the server did not
/// answer. They used to look identical on the notifications screen, which told
/// him he had no decisions when the app had simply not reached the database.
class LoadErrorState extends StatelessWidget {
  const LoadErrorState({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel,
  });

  final String title;

  /// What happened, in his language. Never the provider's own text.
  final String message;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.surfaceRaised,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.cloud_off_rounded,
                size: 28, color: AppColors.red),
          ),
          const SizedBox(height: 16),
          ScriptText(title,
              textAlign: TextAlign.center,
              style: AppTypography.title.copyWith(fontSize: 17)),
          const SizedBox(height: 8),
          ScriptText(message,
              textAlign: TextAlign.center,
              style: AppTypography.subtitle.copyWith(
                  fontSize: 13, height: 1.5, color: AppColors.textDim)),
          if (onRetry != null) ...[
            const SizedBox(height: 18),
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.red),
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: ScriptText(
                  retryLabel ?? AppLocalizations.of(context).retry,
                  style: AppTypography.label.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.red)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Nothing to show, and that is the truth: the read worked and came back empty.
///
/// Deliberately not one grey line on black. The icon, the heading and the line
/// under it say "this is the whole screen, and it is fine".
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          ScriptText(title,
              textAlign: TextAlign.center,
              style: AppTypography.title.copyWith(fontSize: 17)),
          if (body != null) ...[
            const SizedBox(height: 8),
            ScriptText(body!,
                textAlign: TextAlign.center,
                style: AppTypography.subtitle.copyWith(
                    fontSize: 13, height: 1.5, color: AppColors.textDim)),
          ],
          if (action != null) ...[const SizedBox(height: 18), action!],
        ],
      ),
    );
  }
}

/// The two lines a failed read shows, picked by what actually went wrong.
///
/// "Check your connection" is wrong when the connection is fine and a sleeping
/// server took forty seconds: it sends him to fix the one thing that is not
/// broken. Timeout, no network, and a server error each say their own thing.
({String title, String message}) loadFailureText(
    AppLocalizations l, Object? failure) {
  final code = failure is AppException ? failure.code : null;
  switch (code) {
    case 'timeout':
      return (title: l.loadSlowTitle, message: l.loadSlowBody);
    case 'network':
      return (title: l.loadErrorTitle, message: l.loadErrorBody);
    default:
      return (title: l.loadServerTitle, message: l.loadServerBody);
  }
}
