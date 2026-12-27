// The Latin audit the deck is built from.
//
// Every screen in the deck's own fixtures is pumped in Arabic and every run of
// Latin letters that reaches the rendered text is written down with the screen
// it is on. A run is marked A when it is on the allowlist (the FIT CLUB
// wordmark, the plan tiers, EGP, phone numbers, the stored name Mahmoud
// Mohamed) and D when it is not. Single letters count: a unit like "t" is a
// defect.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'support/screen_fixtures.dart';

const _allowedRuns = <String>{
  'FIT', 'CLUB', 'EGP', 'Starter', 'Pro', 'Elite', 'Basic', //
  'Mahmoud', 'Mohamed',
};

final _run = RegExp(r"[A-Za-z][A-Za-z0-9&._'’-]*");

String _classify(String run) => _allowedRuns.contains(run) ? 'A' : 'D';

void main() {
  setUpAll(() async {
    await loadFonts();
    File('/tmp/latin-audit.txt').writeAsStringSync('');
  });

  for (final entry in allScreens().entries) {
    testWidgets('latin audit ${entry.key}', (tester) async {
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
      final navigator =
          tester.state<NavigatorState>(find.byType(Navigator).first);
      unawaited(navigator.pushNamed(screenRoute));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final texts = <String>{};
      for (final widget in tester.widgetList<Text>(find.byType(Text))) {
        final text = widget.data ?? widget.textSpan?.toPlainText() ?? '';
        if (text.trim().isNotEmpty) texts.add(text.trim());
      }
      for (final widget
          in tester.widgetList<TextField>(find.byType(TextField))) {
        final hint = widget.decoration?.hintText;
        if (hint != null && hint.trim().isNotEmpty) texts.add(hint.trim());
      }

      final runs = <String, Set<String>>{};
      for (final text in texts) {
        for (final match in _run.allMatches(text)) {
          final value = match.group(0)!;
          runs
              .putIfAbsent('${_classify(value)}\t$value', () => <String>{})
              .add(text);
        }
      }
      if (runs.isEmpty) return;
      final buffer = StringBuffer('${entry.key}\n');
      final keys = runs.keys.toList()..sort();
      for (final key in keys) {
        final where = runs[key]!.first;
        buffer.writeln('    $key\t$where');
      }
      File('/tmp/latin-audit.txt').writeAsStringSync(buffer.toString(),
          mode: FileMode.append, flush: true);
    });
  }
}
