import 'package:flutter/material.dart';
import 'package:gym_app/core/ui/widgets/forward_arrow.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/photo_backdrop.dart';
import '../widgets/questionnaire_scaffold.dart';

/// "Registration Successful" — his photo, cropped from his own reference. Only
/// the photo's clean upper band survives the crop, so it is used as a
/// top-anchored backdrop fading to black rather than stretched.
///
/// The copy is Arabic like the rest of the flow: the English line his reference
/// carried was the one place two languages sat on one card.
class RegistrationSuccessScreen extends StatelessWidget {
  const RegistrationSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _Interstitial(
      backdrop: 'assets/images/bg_success.jpg',
      icon: Icons.check_rounded,
      title: AppLocalizations.of(context).registrationSuccessful,
      body: AppLocalizations.of(context).registrationSuccessBody,
      actionLabel: AppLocalizations.of(context).registrationSuccessAction,
      fadeFrom: 0.34,
    );
  }
}

/// "Let's Start Your Fitness Journey" — his photo from his reference, in the
/// Arabic voice the rest of the flow speaks.
class JourneyIntroScreen extends StatelessWidget {
  const JourneyIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _Interstitial(
      backdrop: 'assets/images/bg_intro.jpg',
      icon: Icons.bolt,
      title: l.journeyIntroTitle,
      body: l.journeyIntroBody,
      actionLabel: l.startWord,
      fadeFrom: 0.46,
      showDots: true,
    );
  }
}

class _Interstitial extends StatelessWidget {
  const _Interstitial({
    required this.backdrop,
    required this.icon,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.fadeFrom,
    this.showDots = false,
  });

  final String backdrop;
  final IconData icon;
  final String title;
  final String body;
  final String actionLabel;
  final double fadeFrom;
  final bool showDots;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          PhotoBackdrop(asset: backdrop, fadeFrom: fadeFrom),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Column(
                children: [
                  const Spacer(flex: 5),
                  Container(
                    width: 92,
                    height: 92,
                    decoration: const BoxDecoration(color: AppColors.redGlow, shape: BoxShape.circle),
                    child: Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
                        child: Icon(icon, size: 34, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(title,
                      textAlign: TextAlign.center,
                      style: AppTypography.title.copyWith(
                          fontSize: 27, height: 1.16, letterSpacing: -0.6)),
                  const SizedBox(height: 10),
                  Text(body,
                      textAlign: TextAlign.center,
                      style: AppTypography.subtitle.copyWith(fontSize: 13.5, height: 1.45)),
                  const Spacer(flex: 4),
                  SizedBox(
                    height: 52,
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(actionLabel,
                              style: AppTypography.label
                                  .copyWith(fontSize: 15.5, fontWeight: FontWeight.w700)),
                          const SizedBox(width: 8),
                          const ForwardArrow( size: 18, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                  if (showDots) ...[
                    const SizedBox(height: 14),
                    const Center(child: DotsProgress(step: 1)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
