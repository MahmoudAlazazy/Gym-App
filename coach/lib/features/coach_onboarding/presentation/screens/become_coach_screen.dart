import 'package:fit_club_coach/core/ui/widgets/forward_arrow.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/auth_surface.dart';
import '../widgets/coach_fields.dart';

/// His coach entry screen: his artwork as the background layer, our type and
/// cards drawn on top of it.
///
/// The artwork carries the coach, the red slashes and his logo, and it also has a
/// headline, a line of copy and the three benefit rows baked into the pixels. The
/// widget layer owns those elements, so two scrims cover exactly where his copy
/// sits and nothing more: the coach, the slashes and the logo stay as bright as
/// he drew them.
class BecomeCoachScreen extends StatelessWidget {
  const BecomeCoachScreen({super.key, this.onRegister, this.onLogin});

  final VoidCallback? onRegister;
  final VoidCallback? onLogin;

  /// His gym photograph, the same one behind every auth surface in this app.
  static const AssetImage _backdrop = AssetImage('assets/images/auth_bg.jpg');

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full bleed, held to the right of the frame so the rack and the red
          // light stay in shot at any screen height.
          const DecoratedBox(
            decoration: BoxDecoration(image: DecorationImage(
              image: _backdrop, fit: BoxFit.cover, alignment: Alignment.centerRight)),
          ),
          // One scrim over the whole frame, so every line of copy and every card
          // stays readable over the photograph.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xB3050505), Color(0xD9050505), Color(0xF2050505)],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
          ),
          AuthSafeArea(
            // Tall screens spread the blocks, short ones scroll: a fixed column
            // pushed the last line under the home indicator on a real phone.
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(30, 26, 30, 26),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - 52),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Spacer(),
                      GestureDetector(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Row(
                          children: [
                            Text(t.skip,
                                style: AppTypography.bodyText
                                    .copyWith(fontSize: 13.5, height: 1.1)),
                            const SizedBox(width: 4),
                            const DrillChevron(
                                size: 18, color: AppColors.textPrimary),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  // Built like the first onboarding slide: the plain line, then
                  // the accented word on its own line with the line box left
                  // tall enough for its tail, then the paragraph clear of it.
                  // No letter spacing: it breaks Arabic joins and pushes the
                  // word into the edge.
                  Text(t.coachHeroLine1,
                      style: AppTypography.heroTitle.copyWith(
                          fontSize: 38, height: 1.05, letterSpacing: 0)),
                  // One flat grey, not the brand red: over a photograph the red
                  // lands mid-grey in greyscale and disappears over the dark
                  // half of the frame while staying legible over his face, so
                  // the word read as two different words. A single light grey
                  // holds over the whole frame in colour and in greyscale.
                  Text(t.coachHeroLine2,
                      style: AppTypography.heroTitle.copyWith(
                          fontSize: 54,
                          height: 1.3,
                          letterSpacing: 0,
                          color: const Color(0xFFBDBDBD),
                          shadows: const [
                            Shadow(color: Color(0x66000000), blurRadius: 12),
                          ])),
                  const SizedBox(height: 62),
                  SizedBox(
                    width: 250,
                    child: Text(t.becomeCoachBody,
                        style: AppTypography.subtitle.copyWith(
                            fontSize: 13.5, height: 1.55)),
                  ),
                  const SizedBox(height: 28),
                  _Benefit(
                    icon: Icons.fitness_center,
                    title: t.coachBenefit1Title,
                    body: t.coachBenefit1Body,
                  ),
                  const SizedBox(height: 16),
                  _Benefit(
                    icon: Icons.people_alt,
                    title: t.coachBenefit2Title,
                    body: t.coachBenefit2Body,
                  ),
                  const SizedBox(height: 16),
                  _Benefit(
                    icon: Icons.insights,
                    title: t.coachBenefit3Title,
                    body: t.coachBenefit3Body,
                  ),
                  const SizedBox(height: 24),
                  CoachPillButton(
                    label: t.registerAsCoach,
                    onPressed: onRegister,
                    circleArrow: true,
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: GestureDetector(
                      onTap: onLogin,
                      child: Text.rich(
                        TextSpan(
                          text: '${t.alreadyHaveAccount}  ',
                          children: [
                            TextSpan(
                                text: t.login,
                                style: const TextStyle(color: AppColors.red)),
                          ],
                        ),
                        style: AppTypography.caption.copyWith(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ),
                  ),
                ],
              ),
              ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF242424)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.wineDeep,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: const Color(0xFF2A1418)),
            ),
            child: Icon(icon, size: 18, color: AppColors.red),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title.copyWith(fontSize: 13.5)),
                const SizedBox(height: 2),
                Text(body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                        fontSize: 11.5, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
