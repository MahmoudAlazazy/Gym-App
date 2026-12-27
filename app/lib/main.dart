import 'dart:async';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/network/api_config.dart';
import 'core/di/service_locator.dart';
import 'core/i18n/locale_controller.dart';
import 'core/session/session_decision_store.dart';
import 'core/di/container.dart';
import 'features/workouts/presentation/widgets/muscle_map_body.dart';

/// Runs one of the reads that happen before the first frame, with a budget.
///
/// Each of them touches the disk, the keystore or an asset, and a plugin that
/// never answers used to leave the app on the launch screen for good: the
/// person saw the splash and nothing else, with no screen to retry from. The
/// work is still worth doing, so it gets a few seconds and the app starts
/// without it when the budget runs out. The sign-up draft is the one that
/// matters here - it is the same keystore the session tokens live in - and a
/// draft that could not be read costs a few retyped fields, never the app.
Future<void> _beforeFirstFrame(String what, Future<void> work,
    {Duration budget = const Duration(seconds: 3)}) async {
  try {
    await work.timeout(budget);
  } catch (error) {
    debugPrint('[boot] $what was left out: $error');
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The language is read before the first frame: a stored choice always wins,
  // and the first launch decides once from the device and writes it down.
  final locales = LocaleController();
  await _beforeFirstFrame('the stored language', locales.load());

  // The muscle map reads its vendored path data before the first frame.
  await _beforeFirstFrame('the muscle map', MuscleMapBody.preload());

  // A sign-up that was interrupted comes back where it stopped, before the
  // first screen asks the draft anything.
  await _beforeFirstFrame(
      'the unfinished sign-up', ServiceLocator.registrationDraft.restore());

  // The API is where the app lives, and its address has a default, so the app
  // is wired on a plain `flutter run` with no file to create.
  if (ApiConfig.isConfigured) {
    ServiceLocator.init();
    // The features that read their cubit from the container register it here,
    // so the screens stay free of the wiring.
    registerFeatureModules();
  }
  // With no API address the app runs in demo mode: no repositories, and the
  // screens fall back to their local fixtures.

  runApp(GymApp(locales: locales, decisions: SessionDecisionStore()));

  // The notification permission is asked once, after the first frame and not
  // while the app is still drawing. A refusal changes nothing: the in-app list
  // keeps working, and the ask itself can never fail the start.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(ServiceLocator.notificationPresenter.ensurePermission());
  });

  // Push is a best effort on top of the in-app list, and it starts after the
  // first frame: a phone with no Play services, a project with no key or a slow
  // network must never stand between the person and the app.
  if (ApiConfig.isConfigured) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ServiceLocator.startPush());
    });
  }
}
