import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/artwork_backdrop.dart';
import '../widgets/coach_fields.dart';

/// The end of the application.
///
/// His artwork carries the check badge high in the frame and the barbell across
/// the bottom, and leaves a dark band between them for exactly this: the
/// headline, the paragraph and the one button are real widgets placed in that
/// band, and nothing else is drawn. There is no second tick, because the badge in
/// the artwork already is one.
///
/// The copy says the application is under review, not that a coach account now
/// exists, because it does not: the role changes on approval and nowhere else.
class CoachRegistrationSuccessScreen extends StatelessWidget {
  const CoachRegistrationSuccessScreen({super.key, this.onGoToLogin});

  /// His clean success frame: 738x1600, sent with the status bar and the home
  /// indicator already removed, so nothing is cropped here.
  static const AssetImage _artwork = AssetImage('assets/images/coach_success_bg.jpg');
  static const double _artworkAspect = 738 / 1600;

  final VoidCallback? onGoToLogin;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final h = constraints.maxHeight;
          return Stack(
            fit: StackFit.expand,
            children: [
              const ArtworkBackdrop(image: _artwork, frameAspect: _artworkAspect),
              // The copy lives in the dark band his artwork leaves between the
              // badge and the barbell. The badge's glow reaches further down than
              // the circle itself, so the band starts at 52%, below the glow, and
              // ends at 73%, above the barbell.
              Positioned(
                top: h * 0.52,
                bottom: h * 0.27,
                left: 28,
                right: 28,
                // Short screens and long Arabic copy: the band scales its own
                // content down rather than overflowing the space the artwork
                // leaves for it.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: MediaQuery.sizeOf(context).width - 56,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                    Text(t.successLine1,
                        textAlign: TextAlign.center,
                        style: AppTypography.heroTitle.copyWith(
                            fontSize: 27, height: 1.02, letterSpacing: 0.4)),
                    Text(t.successLine2,
                        textAlign: TextAlign.center,
                        style: AppTypography.heroTitle.copyWith(
                            fontSize: 27, height: 1.02, letterSpacing: 0.4)),
                    const SizedBox(height: 12),
                    Text(t.underReview,
                        textAlign: TextAlign.center,
                        style: AppTypography.subtitle
                            .copyWith(fontSize: 12.5, height: 1.55)),
                    const SizedBox(height: 18),
                        CoachPillButton(
                          label: t.goToLogin,
                          onPressed: onGoToLogin,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
