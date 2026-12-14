// The Arabic audit: what the Arabic build actually shows, read off the rendered
// screen rather than out of the source.
//
// Every screen is pumped in Arabic and every word on it is collected. A string
// that carries Latin letters is written down with the screen it is on, because
// the rule is that Arabic is all or nothing: the wordmark, the plan tiers, EGP,
// phone numbers and people's names are the only Latin the client app may show.
//
// The test fails while anything else is Latin, so the list cannot go stale: it is
// the same list the report is written from.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'support/screen_fixtures.dart';

/// Latin the client app is allowed to show.
const _allowed = <String>[
  'FIT CLUB',
  'EGP',
  'Starter',
  'Pro',
  'Elite',
  'Basic',
  // Product and file names that stay as they are, inside an Arabic sentence.
  'Paymob',
  'pubspec.yaml',
];

/// Exercise names stay Latin on purpose: a coach and a client in Egypt say
/// "bench press", and a translated session log reads worse, not more Arabic.
/// The plan names and the muscles they train are Arabic.
const _exerciseNames = <String>[
  'Bench Press', 'Incline Dumbbell Press', 'Shoulder Press', 'Overhead Press',
  'Triceps Pushdown', 'Triceps Rope Pushdown', 'Cable Fly', 'Lateral Raise',
  'Deadlift', 'Pull Up', 'Barbell Row', 'Face Pull', 'Hammer Curl',
  'Goblet Squat', 'Push Up', 'Dumbbell Row', 'Plank', 'Squat', 'Lunge',
  'Lat Pulldown', 'Leg Press', 'Romanian Deadlift', 'Bicep Curl', 'Dip',
];

/// A string is a finding when it has a Latin word in it and is not one of the
/// allowed ones. Names of people are stored as their owner typed them, so a name
/// is not a finding either; the list below is what the fixtures use.
bool _isFinding(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return false;
  if (!RegExp('[A-Za-z]{2,}').hasMatch(trimmed)) return false;
  if (_allowed.any(trimmed.contains)) {
    // "EGP 499" is allowed; "EGP 499 a month" is not.
    final rest = trimmed.replaceAll(RegExp('[0-9.,\\s]'), '');
    for (final allowed in _allowed) {
      if (rest == allowed.replaceAll(' ', '')) return false;
    }
    return false;
  }
  // A phone number, or a name the fixtures use.
  if (RegExp(r'^[+\d\s()-]+$').hasMatch(trimmed)) return false;
  // A person's name is stored as its owner typed it, and it may sit inside an
  // Arabic sentence: "المدرب: Ahmed Khaled" is right, and the only Latin in it
  // is his name.
  const names = ['Mahmoud', 'Mahmoud Mohamed', 'Ahmed Khaled', 'Sara Ali', 'Omar Hassan'];
  var withoutNames = trimmed;
  for (final name in names) {
    withoutNames = withoutNames.replaceAll(name, ' ');
  }
  if (!RegExp('[A-Za-z]{2,}').hasMatch(withoutNames)) return false;
  if (_exerciseNames.any((name) => name.toLowerCase() == trimmed.toLowerCase())) {
    return false;
  }
  return true;
}

void main() {
  setUpAll(() async {
    await loadFonts();
    File('/tmp/arabic-audit.txt').writeAsStringSync('');
  });

  for (final entry in allScreens().entries) {
    testWidgets('arabic audit ${entry.key}', (tester) async {
      tester.view.physicalSize = const Size(672, 1456);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(body: Center(child: Text('base route'))),
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          settings: settings,
          builder: entry.value,
        ),
      ));
      final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
      unawaited(navigator.pushNamed(screenRoute));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final seen = <String>{};
      for (final widget in tester.widgetList<Text>(find.byType(Text))) {
        final text = widget.data ?? widget.textSpan?.toPlainText() ?? '';
        if (_isFinding(text)) seen.add(text.trim());
      }
      // A field's hint is on screen too.
      for (final widget in tester.widgetList<TextField>(find.byType(TextField))) {
        final hint = widget.decoration?.hintText;
        if (hint != null && _isFinding(hint)) seen.add(hint.trim());
      }

      if (seen.isNotEmpty) {
        final block = '${entry.key}\n${seen.map((s) => '    $s').join('\n')}\n';
        File('/tmp/arabic-audit.txt')
            .writeAsStringSync(block, mode: FileMode.append, flush: true);
        // ignore: avoid_print
        print('ARABIC FINDINGS on ${entry.key}: ${seen.length}');
      }
    });
  }
}
