import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations_en.dart';
import '../onboarding_cubit.dart';

/// One line of a slide's headline. The accent line is the red one and is set
/// larger than the lines around it.
class _Headline {
  const _Headline(this.text, {this.accent = false});

  final String text;
  final bool accent;
}

/// The walkthrough a coach sees the first time the app opens: three slides,
/// each with its own artwork and its own lines, one dot per slide.
///
/// It is the client app's walkthrough in the coach's words, and like that one it
/// is English only and laid out left to right whatever language the app is
/// running: the artwork and the type were made for that composition.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinish, this.initialPage = 0});

  /// Which slide opens first. Only the review captures use anything but zero.
  final int initialPage;

  /// Called on the last slide, and by Skip. The gate remembers the answer, so
  /// this runs once per install.
  final VoidCallback onFinish;

  static const slides = <String>[
    'assets/images/onboard_hero.jpg',
    'assets/images/onboard_run.jpg',
    'assets/images/onboard_reps.jpg',
  ];

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final PageController _pages = PageController(initialPage: widget.initialPage);
  late final OnboardingCubit _cubit = OnboardingCubit(initialPage: widget.initialPage);

  @override
  void dispose() {
    _pages.dispose();
    _cubit.close();
    super.dispose();
  }

  void _next() {
    if (!_cubit.isLast(OnboardingScreen.slides.length)) {
      _pages.nextPage(duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
      return;
    }
    widget.onFinish();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OnboardingCubit, OnboardingState>(
      bloc: _cubit,
      builder: (context, onboarding) => _screen(onboarding),
    );
  }

  Widget _screen(OnboardingState onboarding) {
    final l = AppLocalizationsEn();
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _pages,
              itemCount: OnboardingScreen.slides.length,
              onPageChanged: _cubit.show,
              itemBuilder: (context, i) => _slide(i, l),
            ),
            Positioned(
              top: 22 + MediaQuery.of(context).padding.top,
              right: 22,
              child: GestureDetector(
                onTap: widget.onFinish,
                child: ScriptText(l.coachOnboardingSkip,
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
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < OnboardingScreen.slides.length; i++) ...[
                        _dot(i == onboarding.index),
                        if (i < OnboardingScreen.slides.length - 1)
                          const SizedBox(width: 9),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: onboarding.index == OnboardingScreen.slides.length - 1
                        ? l.coachOnboardingFinish
                        : l.coachOnboardingNext,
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
      ),
    );
  }

  /// The headline for a slide: one entry per line, and the line marked accent
  /// is the red one, set larger than the others.
  List<_Headline> _headlines(int i, AppLocalizationsEn l) => [
        [_Headline(l.coachOnboardingOneA), _Headline(l.coachOnboardingOneB, accent: true)],
        [_Headline(l.coachOnboardingTwoA), _Headline(l.coachOnboardingTwoB, accent: true)],
        [_Headline(l.coachOnboardingThreeA), _Headline(l.coachOnboardingThreeB, accent: true)],
      ][i];

  Widget _slide(int i, AppLocalizationsEn l) {
    final lines = _headlines(i, l);
    final body = [
      l.coachOnboardingOneBody,
      l.coachOnboardingTwoBody,
      l.coachOnboardingThreeBody,
    ][i];
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(OnboardingScreen.slides[i],
            fit: BoxFit.cover, alignment: const Alignment(0, -0.25)),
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
              for (var line = 0; line < lines.length; line++)
                Text(
                  lines[line].text,
                  textAlign: TextAlign.start,
                  style: AppTypography.heroTitle.copyWith(
                    fontSize: lines[line].accent ? 58 : 46,
                    height: 0.90,
                    color: lines[line].accent ? AppColors.red : Colors.white,
                  ),
                ),
              // The display face's descenders reach below its line box, so the
              // headline needs room before the red rule.
              const SizedBox(height: 26),
              Container(width: 62, height: 3, color: AppColors.red),
              const SizedBox(height: 16),
              // Full width of the column: the coach's first line is longer than
              // the client's, and a 250 cap broke it mid-sentence.
              ScriptText(
                body,
                style: AppTypography.subtitle.copyWith(
                  fontSize: 16.5,
                  height: 1.55,
                  color: const Color(0xFFE9E9E9),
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
