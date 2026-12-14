import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/navigation/app_routes.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';

/// The walkthrough: three slides, each with its own artwork and its own two
/// lines, and one dot per slide.
///
/// It used to be one slide with three decorative dots, which is why the dots did
/// not match what he saw. The dots now track the page, sit in their own band
/// above the button with real space, and the whole column respects the bottom
/// safe area so a gesture-nav phone does not put the button under the bar.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.onSkip});

  final VoidCallback? onSkip;

  /// One entry per slide: artwork, the first headline line, and an optional
  /// second line that is drawn in red under it. Images are the owner's artwork.
  static const slides = <(String, String, String?)>[
    ('assets/images/onboard_hero.jpg', 'onboardingTitleOne', 'slideOneTitleAccent'),
    ('assets/images/hero_workout_plan.jpg', 'slideTwoTitle', null),
    ('assets/images/formcheck.jpg', 'slideThreeTitle', null),
  ];

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_index < OnboardingScreen.slides.length - 1) {
      _pages.nextPage(
          duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
      return;
    }
    Navigator.of(context).pushReplacementNamed(AppRoutes.chooseAccountType);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: OnboardingScreen.slides.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => _slide(i, l),
          ),
          Positioned(
            top: 8 + MediaQuery.of(context).padding.top,
            right: 22,
            child: GestureDetector(
              onTap: widget.onSkip ??
                  () => Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.chooseAccountType),
              child: ScriptText(l.skip,
                  style: AppTypography.label
                      .copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: bottomInset + 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // The indicator has its own band: 18 above it, 16 below it, and
                // the button keeps its own block underneath.
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < OnboardingScreen.slides.length; i++) ...[
                      _dot(i == _index),
                      if (i < OnboardingScreen.slides.length - 1) const SizedBox(width: 9),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  // The last page finishes the walkthrough, so it says so: a
                  // button labelled NEXT there promises another page.
                  label: _index == OnboardingScreen.slides.length - 1
                      ? l.onboardingFinish
                      : l.nextCaps,
                  height: 56,
                  radius: 28,
                  icon: const Icon(Icons.arrow_forward, color: Colors.white, size: 22),
                  onPressed: _next,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _slide(int i, AppLocalizations l) {
    final (image, _, accentKey) = OnboardingScreen.slides[i];
    final copy = [
      (l.onboardingTitleOne, l.onboardingBodyOne),
      (l.onboardingTitleTwo, l.onboardingBodyTwo),
      (l.onboardingTitleThree, l.onboardingBodyThree),
    ][i];
    final accent = accentKey == null
        ? null
        : [l.slideOneTitleAccent, null, null][i];
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(image, fit: BoxFit.cover, alignment: const Alignment(0, -0.25)),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x99000000),
                Color(0x00000000),
                Color(0xCC000000),
                Color(0xF2050505),
                AppColors.background,
              ],
              stops: [0, 0.24, 0.58, 0.74, 0.88],
            ),
          ),
        ),
        Positioned(
          left: 22,
          right: 22,
          // Clear of the indicator band (18 + dot + 16) and of the button.
          bottom: 150 + MediaQuery.of(context).padding.bottom,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The headline is the reference's two-line shape: the first line
              // white, the second red, both in the heavy italic display face.
              if (accent == null)
                ScriptText(copy.$1,
                    style: AppTypography.heroTitle.copyWith(color: Colors.white))
              else if (ScriptText.isArabic(copy.$1) ||
                  ScriptText.isArabic(accent))
                // Arabic does not share the Latin display face's leading: the
                // fallback face has taller ascenders and deeper descenders, so
                // it gets its own size and line height and a gap between the
                // lines. Both lines are stretched to one box so their right
                // edges sit on the same margin.
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(copy.$1,
                        textAlign: TextAlign.start,
                        style: AppTypography.heroTitle.copyWith(
                            fontSize: 56, height: 1.0)),
                    const SizedBox(height: 13),
                    // The fallback face gives ر and ك different side bearings,
                    // so equal boxes leave the ink 10px apart. The nudge puts
                    // both right edges on the same margin.
                    Transform.translate(
                      offset: const Offset(5, 0),
                      child: Text(accent,
                          textAlign: TextAlign.start,
                          style: AppTypography.heroTitle.copyWith(
                              fontSize: 56,
                              height: 1.0,
                              color: AppColors.red)),
                    ),
                  ],
                )
              else
                // One paragraph with a red second line, so both lines share the
                // display face's leading instead of stacking two text blocks.
                Text.rich(
                  TextSpan(children: [
                    TextSpan(
                        text: copy.$1,
                        style: const TextStyle(color: Colors.white)),
                    TextSpan(
                        text: '\n',
                        style: const TextStyle(color: Colors.white)),
                    TextSpan(
                        text: accent, style: const TextStyle(color: AppColors.red)),
                  ]),
                  style: AppTypography.heroTitle,
                ),
              // The display face's descenders reach below its line box, so the
              // two-line headline needs more room before the red rule than the
              // one-line slides do.
              SizedBox(height: accent == null ? 14 : 26),
              Container(width: 62, height: 3, color: AppColors.red),
              const SizedBox(height: 16),
              SizedBox(
                width: 250,
                child: ScriptText(
                  copy.$2,
                  style: AppTypography.subtitle.copyWith(
                    fontSize: 16.5,
                    height: 1.55,
                    color: const Color(0xFFE9E9E9),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dot(bool active) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: active ? 22 : 9,
        height: 9,
        decoration: BoxDecoration(
          color: active ? AppColors.red : AppColors.borderSoft,
          borderRadius: BorderRadius.circular(5),
        ),
      );
}
