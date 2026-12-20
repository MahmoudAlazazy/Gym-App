import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Shown when the database is missing a file that has not been run yet.
///
/// The alternative - an empty list or a fresh form - reads as "you have no data",
/// which is a lie the person cannot see through. This says the file's name.
class MissingSchemaScreen extends StatelessWidget {
  const MissingSchemaScreen({super.key, required this.file, this.detail});

  final String file;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.setupNeededTitle,
                  style:
                      AppTypography.title.copyWith(fontSize: 24, height: 1.1)),
              const SizedBox(height: 12),
              Text(t.setupNeededBody,
                  style: AppTypography.subtitle
                      .copyWith(fontSize: 14, height: 1.5)),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Text(t.setupNeededSchema,
                    style: AppTypography.label
                        .copyWith(fontSize: 14, color: AppColors.red)),
              ),
              // The person reads a sentence above; the file name and the
              // provider's own words stay here, for whoever runs the server.
              if (file.isNotEmpty || detail != null) ...[
                const SizedBox(height: 14),
                Text([file, if (detail != null) detail!].join(' · '),
                    style: AppTypography.caption
                        .copyWith(fontSize: 11.5, color: AppColors.textMuted)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A coach whose application is with the admin: the truth about his account, on
/// every launch, instead of the registration form again.
class CoachPendingScreen extends StatelessWidget {
  const CoachPendingScreen({super.key, this.onBackToApp});

  final VoidCallback? onBackToApp;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0x1AFFC53D),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0x66FFC53D)),
                ),
                child: Text(t.pendingBadge,
                    style: AppTypography.label.copyWith(
                        fontSize: 10,
                        letterSpacing: 0.6,
                        color: AppColors.gold)),
              ),
              const SizedBox(height: 16),
              Text(t.underReview,
                  style: AppTypography.subtitle
                      .copyWith(fontSize: 14, height: 1.55)),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: onBackToApp ?? () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.red,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(t.goToDashboard,
                      style: AppTypography.label
                          .copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
