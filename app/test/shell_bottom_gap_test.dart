import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/navigation/root_shell.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// The bar owns the strip the gesture bar sits in, so nothing above it may
/// leave that strip blank a second time.
void main() {
  const inset = 34.0;

  Future<void> pumpShell(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: inset);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: RootShell(
        tabs: const [
          RootTab(
            icon: Icons.home,
            label: 'Home',
            // A tab whose page keeps its own SafeArea, the way the real ones do.
            screen: SafeArea(
              child: SizedBox.expand(
                  key: ValueKey('page'), child: ColoredBox(color: Colors.red)),
            ),
          ),
        ],
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('a page inside the shell reaches the bar, not the inset above it',
      (tester) async {
    await pumpShell(tester);
    final page = tester.getRect(find.byKey(const ValueKey('page')));
    final barTop = 800 - (64 + inset);
    expect(page.bottom, closeTo(barTop, 0.5),
        reason: 'the page ends where the bar starts, with no blank strip '
            'between them: the bar already covers the gesture bar');
  });
}
