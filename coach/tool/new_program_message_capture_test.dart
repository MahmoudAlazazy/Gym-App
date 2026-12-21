// Where the save message in "new program" lands, before and after.
//
//   flutter test --no-pub tool/new_program_message_capture_test.dart --update-goldens
//
// The default label is `after`, which is the screen as it ships now: the message
// sits above the save button. The `before-*` pictures in the docs folder were
// taken on the code before the move (commit ba035047), when the message was the
// last thing at the end of the form and a press on save looked like nothing
// happening. `--dart-define=NP_LABEL=before` still names the files, but only the
// old layout makes them mean that.
//
// The coach fills the form, presses save with no exercise in any day, and the
// screen refuses. These pictures are what he sees when it does: the top of the
// form as it stands after the press, the bottom of the same form scrolled down,
// and - with the label `after` - the message sitting above the button.
import 'dart:io';

import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/core/ui/widgets/primary_button.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/new_program_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/material_icon_font.dart';

const String _label = String.fromEnvironment('NP_LABEL', defaultValue: 'after');

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      loader.addFont(Future.value(ByteData.view(File(path).readAsBytesSync().buffer)));
    }
    await loader.load();
  }

  await load('Inter', [
    'assets/fonts/Inter-400.ttf',
    'assets/fonts/Inter-500.ttf',
    'assets/fonts/Inter-600.ttf',
    'assets/fonts/Inter-700.ttf',
  ]);
  await load('Cairo', [
    'assets/fonts/Cairo-400.ttf',
    'assets/fonts/Cairo-600.ttf',
    'assets/fonts/Cairo-700.ttf',
  ]);
  await load('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-700.ttf',
    'assets/fonts/BarlowCondensed-800.ttf',
    'assets/fonts/BarlowCondensed-700-italic.ttf',
    'assets/fonts/BarlowCondensed-800-italic.ttf',
  ]);
  final iconFile = materialIconFont();
  if (iconFile != null) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  Future<void> openAndRefuse(WidgetTester tester) async {
    // A phone, not a poster: the height that makes the form scroll.
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(AppScope.demo(
      backend: DemoBackend(instant: true),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const NewProgramScreen(),
      ),
    ));
    await tester.pumpAndSettle();

    // A name for the program, and no exercise anywhere: the case the message is
    // written for.
    await tester.enterText(find.byType(TextField).first, 'تضخيم أ');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
  }

  Future<void> shoot(WidgetTester tester, String name) async {
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('../../docs/visual-baseline-coach/new-program-message/$name.png'));
  }

  testWidgets('right after the press', (tester) async {
    await openAndRefuse(tester);
    await shoot(tester, '$_label-top');
  });

  testWidgets('the bottom of the same form', (tester) async {
    await openAndRefuse(tester);
    // What a coach does when nothing happens: scroll down to look for a reason.
    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    await shoot(tester, '$_label-bottom');
  });
}
