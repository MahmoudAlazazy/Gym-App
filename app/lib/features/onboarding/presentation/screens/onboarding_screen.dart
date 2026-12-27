import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import 'package:gym_app/core/ui/widgets/forward_arrow.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/navigation/app_routes.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';

/// One line of a slide's headline. The accent line is the red one and is set
/// larger than the lines around it.
class _Headline {
  const _Headline(this.text, {this.accent = false});

  final String text;
  final bool accent;
}

/// The walkthrough: three slides, each with its own artwork and its own two
/// lines, and one dot per slide.
///
/// It used to be one slide with three decorative dots, which is why the dots did
/// not match what he saw. The dots now track the page, sit in their own band
/// above the button with real space, and the whole column respects the bottom
/// safe area so a gesture-nav phone does not put the button under the bar.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.onSkip, this.initialSlide = 0});

  final VoidCallback? onSkip;

  /// Which slide opens. The app always opens the first; a capture of one slide
  /// on its own passes its own index, so the strip does not have to be swiped.
  final int initialSlide;

  /// One entry per slide: the artwork, and nothing else. The headline for each
  /// slide is built from copy in [_headlines].
  static const slides = <String>[
    'assets/images/onboard_hero.jpg',
    'assets/images/onboard_run.jpg',
    'assets/images/onboard_reps.jpg',
  ];

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final _pages = PageController(initialPage: widget.initialSlide);

  /// Which slide is showing. A notifier rather than setState: the dots and the
  /// button are the only things a page turn changes.
  late final _index = ValueNotifier<int>(widget.initialSlide);

  @override
  void dispose() {
    _pages.dispose();
    _index.dispose();
    super.dispose();
  }

  void _next() {
    if (_index.value < OnboardingScreen.slides.length - 1) {
      _pages.nextPage(
          duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
      return;
    }
    context.pushReplacement(AppRoutes.signIn);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: _index,
      builder: (context, index, _) => _page(context, index),
    );
  }

  Widget _page(BuildContext context, int index) {
    // The walkthrough speaks the app's language: Arabic in the Arabic build,
    // English in the English one. The artwork is his either way.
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
            onPageChanged: (i) => _index.value = i,
            itemBuilder: (context, i) => _slide(i, l),
          ),
          Positioned(
            top: 22 + MediaQuery.of(context).padding.top,
            right: 22,
            child: GestureDetector(
              onTap: widget.onSkip ??
                  () => context.pushReplacement(AppRoutes.signIn),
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
                    for (var i = 0;
                        i < OnboardingScreen.slides.length;
                        i++) ...[
                      _dot(i == index),
                      if (i < OnboardingScreen.slides.length - 1)
                        const SizedBox(width: 9),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  // The last page finishes the walkthrough, so it says so: a
                  // button labelled NEXT there promises another page.
                  label: index == OnboardingScreen.slides.length - 1
                      ? l.onboardingFinish
                      : l.nextCaps,
                  height: 56,
                  radius: 28,
                  // The arrow follows the reading direction. It comes from the
                  // shared widget: picking the glyph here by hand is what let
                  // Material mirror it a second time and point it backwards.
                  icon: const ForwardArrow(color: Colors.white, size: 22),
                  onPressed: _next,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The headline for a slide: one entry per line, and the line marked accent
  /// is the red one, set larger than the others.
  List<_Headline> _headlines(int i, AppLocalizations l) => [
        [
          _Headline(l.onboardingTitleOne),
          _Headline(l.slideOneTitleAccent, accent: true)
        ],
        [
          _Headline(l.onboardingTitleTwoA),
          _Headline(l.onboardingTitleTwoB, accent: true),
          _Headline(l.onboardingTitleTwoC),
        ],
        [
          _Headline(l.onboardingTitleThreeA),
          _Headline(l.onboardingTitleThreeB, accent: true)
        ],
      ][i];

  Widget _slide(int i, AppLocalizations l) {
    final lines = _headlines(i, l);
    final body =
        [l.onboardingBodyOne, l.onboardingBodyTwo, l.onboardingBodyThree][i];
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
              _headlineBlock(lines, slant: i == 1),
              // The display face's descenders reach below its line box, so the
              // headline needs room before the red rule, more so when the block
              // is slanted.
              SizedBox(height: lines.length == 1 ? 14 : (i == 1 ? 34 : 26)),
              Container(width: 62, height: 3, color: AppColors.red),
              const SizedBox(height: 16),
              SizedBox(
                width: 250,
                child: ScriptText(
                  body,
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

  /// The headline block: the display face on its own tight leading, one line
  /// per entry, the accent line red and set larger.
  Widget _headlineBlock(List<_Headline> lines, {required bool slant}) {
    final block = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < lines.length; i++) ...[
          if (i > 0) SizedBox(height: slant ? 8 : 0),
          _headlineLine(lines[i], lines[i].accent ? 58 : 46, slant),
        ],
      ],
    );
    if (!slant) return block;
    // The reference slants the block with the photo, so the lines follow the
    // treadmill's line instead of sitting flat.
    return Transform.rotate(angle: -0.045, child: block);
  }

  Widget _headlineLine(_Headline line, double size, bool slant) => Text(
        line.text,
        textAlign: TextAlign.start,
        style: AppTypography.heroTitle.copyWith(
          fontSize: size,
          height: slant ? 0.92 : 0.90,
          color: line.accent ? AppColors.red : Colors.white,
        ),
      );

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
