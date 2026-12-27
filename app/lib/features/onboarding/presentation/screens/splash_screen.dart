import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/session/session_decision_store.dart';

import '../../../../core/session/session_gate.dart';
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
  const SplashScreen({super.key, this.gate});

  /// Decides where the app opens. Null in a golden test, which only needs the
  /// artwork; the app passes the real one, built from the service locator.
  final SessionGate? gate;

  /// How long the finished frame stays on screen: long enough to register the
  /// brand, short enough not to feel like a stall.
  static const Duration minimumHold = Duration(milliseconds: 1800);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const AssetImage _frame =
      AssetImage('assets/images/splash_full_ar.jpg');

  Timer? _timer;
  bool _left = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _startWhenReady();
  }

  void _startWhenReady() {
    // The artwork is warmed but never waited on: a picture that never decodes
    // may cost the frame, never the way out of the splash.
    unawaited(precacheImage(_frame, context).catchError((Object _) {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _timer != null) return;
      _timer = Timer(SplashScreen.minimumHold, () => unawaited(_leave()));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _leave() async {
    if (_left || !mounted) return;
    _left = true;
    final gate = widget.gate;
    // No gate (a screenshot, a design test): the walkthrough is the safe start.
    SessionDecision decision;
    try {
      decision = gate == null
          ? const SessionDecision(SessionDestination.onboarding)
          : await gate.decide();
    } catch (_) {
      // Nothing may keep the first screen: the gate answers "unreachable"
      // itself for a slow or failed read, so anything that reaches here is a
      // fault in the read, and the screen that offers the retry is the honest
      // place to be. Before this, the throw left the splash up for good.
      decision = const SessionDecision(SessionDestination.unreachable);
    }
    if (!mounted) return;
    // The router guards the screens that need a session; it reads this answer
    // rather than asking the gate a second time.
    SessionScope.maybeOf(context)?.record(decision);
    context.go(AppRoutes.routeFor(decision), extra: decision);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => unawaited(_leave()),
        child: const ArtworkBackdrop(image: _frame, frameAspect: 738 / 1600),
      ),
    );
  }
}
