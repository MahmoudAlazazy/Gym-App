// The content page renders what the admin wrote: headings, paragraphs, bold,
// a bulleted list, a numbered list and a link, all through the app's own style
// sheet. Structural on purpose (no golden): the page is text, and a pixel test
// would only re-assert the font file of whichever Flutter made it.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/content/domain/content_page.dart';
import 'package:gym_app/features/content/domain/content_source.dart';
import 'package:gym_app/features/content/presentation/screens/content_page_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

class _FakeSource implements ContentSource {
  const _FakeSource(this.page);
  final ContentPage page;
  @override
  Future<ContentPage?> bySlug(String slug) async => page;
}

const _body = '''
## Before you start

Read this once, then come back to it when the programme gets hard.

### The three rules

- Train **four days** a week, not five.
- Log every set, even the bad ones.

### What a week looks like

1. Push
2. Pull

See the [training guide](https://example.com/guide) for the full list.
''';

Future<void> _pump(WidgetTester tester, String locale) async {
  tester.view.physicalSize = const Size(672, 1500);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  final page = ContentPage(
    slug: 'getting-started',
    titleAr: 'ابدأ من هنا',
    titleEn: 'Start here',
    bodyAr: _body,
    bodyEn: _body,
  );
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.dark,
    locale: Locale(locale),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: ContentPageHost(slug: 'getting-started', source: _FakeSource(page)),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a page the admin wrote renders every block it carries',
      (tester) async {
    await _pump(tester, 'en');

    // The title comes from the page, not from the app.
    expect(find.text('Start here'), findsOneWidget);
    // A heading, a paragraph and the bold run inside a list item.
    expect(find.text('Before you start'), findsOneWidget);
    expect(find.textContaining('Read this once'), findsOneWidget);
    expect(find.text('Train four days a week, not five.'), findsOneWidget);
    // Both list forms, in order.
    expect(find.text('Log every set, even the bad ones.'), findsOneWidget);
    expect(find.text('Push'), findsOneWidget);
    expect(find.text('Pull'), findsOneWidget);
    // A link keeps its text and is not turned into a button.
    expect(find.textContaining('training guide'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
  });

  testWidgets('the Arabic page shows the Arabic title', (tester) async {
    await _pump(tester, 'ar');
    expect(find.text('ابدأ من هنا'), findsOneWidget);
  });
}
