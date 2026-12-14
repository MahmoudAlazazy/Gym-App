import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/ui/navigation/app_routes.dart';
import '../../../../core/ui/widgets/artwork_backdrop.dart';

/// The splash: his frame, full bleed, and nothing drawn over it.
///
/// His artwork already carries the word mark and the tagline, so there is no
/// second copy of them as widgets, no scrim and no gradient. The frame is
/// 738x1600, which is within a tenth of a percent of his canvas, so
/// [ArtworkBackdrop] fills the screen with a crop too small to see.
///
/// It never waits for a tap: the hold starts only once the frame is decoded and
/// painted, so a slow first launch shows his image rather than a still that never
/// moves, and a fast one does not flash.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  /// How long the finished frame stays on screen: long enough to register the
  /// brand, short enough not to feel like a stall.
  static const Duration minimumHold = Duration(milliseconds: 1800);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const AssetImage _frame = AssetImage('assets/images/splash_full.jpg');

  Timer? _timer;
  bool _left = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    unawaited(_startWhenReady());
  }

  Future<void> _startWhenReady() async {
    await precacheImage(_frame, context);
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _timer != null) return;
      _timer = Timer(SplashScreen.minimumHold, _leave);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _leave() {
    if (_left || !mounted) return;
    _left = true;
    Navigator.of(context).pushReplacementNamed(AppRoutes.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _leave,
        child: const ArtworkBackdrop(image: _frame, frameAspect: 738 / 1600),
      ),
    );
  }
}
