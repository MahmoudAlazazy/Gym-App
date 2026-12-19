//   flutter test --no-pub tool/profile_preview_capture_test.dart --update-goldens
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'profile_preview.dart';
import 'stills_overrides.dart';

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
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
  ]);
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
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

  testWidgets('profile design preview', (tester) async {
    useStills();
    tester.view.physicalSize = const Size(672, 2000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    for (final locale in const ['ar', 'en']) {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(locale),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const ProfilePreview(
          name: '3zaZy',
          account: 'mahmoudazazy2002@gmail.com',
          coachName: 'Ahmed Shawky',
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-profile-preview-$locale.png'));
    }
  });
}

/// Serves every image request from the png copies on disk, so a capture draws
/// the same picture on every run instead of waiting on the network.
void useStills() {
  final stills = jsonDecode(File('/tmp/stills/index.json').readAsStringSync())
      as Map<String, dynamic>;
  HttpOverrides.global = StillsOverrides(
      StillsClient({for (final e in stills.entries) e.key: e.value as String}));
  addTearDown(() => HttpOverrides.global = null);
}
