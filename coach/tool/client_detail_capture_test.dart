// The client-details screen at phone width, in English and in Arabic, from the
// live API.
//
//   flutter test --no-pub tool/client_detail_capture_test.dart --update-goldens
//
// Every value in these pictures came back from https://fitclub-api-9nnt.onrender.com
// during the run: the coach token is the demo coach's, read from
// /tmp/coach_tok.txt.
import 'dart:io';
import 'dart:typed_data';

import 'package:file/file.dart' as pkgfile;
import 'package:file/local.dart' as pkgfile;
import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/ui/widgets/network_photo.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_cache_manager/src/result/file_info.dart';
import 'package:flutter_cache_manager/src/result/file_response.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/clients/data/api_clients_repository.dart';
import 'package:fit_club_coach/features/clients/presentation/clients_cubit.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/client_detail_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/material_icon_font.dart';

const String _base = 'https://fitclub-api-9nnt.onrender.com';

/// The client the reference was drawn from.
const String _clientId = '2f301048-81c5-469c-ade4-7f20fbedc680';

/// A cache that answers every picture with a real plate, so the screenshot
/// shows the card the way it looks with a meal photo in it. The phone uses the
/// client's own check-in photo; a widget test has no network and no plugin.
class _PlateCache implements BaseCacheManager {
  pkgfile.File? _file;

  pkgfile.File _stored() {
    final existing = _file;
    if (existing != null) return existing;
    const fs = pkgfile.LocalFileSystem();
    final file = fs.file('${fs.systemTempDirectory.path}/capture-plate.jpg')
      ..writeAsBytesSync(File('tool/meal_dish.jpg').readAsBytesSync());
    _file = file;
    return file;
  }

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) =>
      Stream<FileResponse>.value(FileInfo(_stored(), FileSource.Cache,
          DateTime.now().add(const Duration(hours: 1)), url));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Store implements TokenStore {
  _Store(this.token);

  final String token;

  @override
  Future<String?> readAccessToken() async => token;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<void> save({required String accessToken, required String refreshToken}) async {}

  @override
  Future<void> clear() async {}
}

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

Future<void> _shoot(WidgetTester tester, String name, Widget screen, Locale locale,
    {double height = 1456}) async {
  tester.view.physicalSize = Size(728, height);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: locale,
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: ImageCacheScope(cacheManager: _PlateCache(), child: screen),
  ));
  await tester.pumpAndSettle();
  // The hero's picture decodes off the frame, and a golden does not wait for
  // it: without this the band comes out black even though the app shows it.
  await tester.runAsync(() async {
    for (final asset in const [
      'assets/images/home_coach.jpg',
      'assets/images/meal_dish.jpg',
    ]) {
      await precacheImage(
          AssetImage(asset), tester.element(find.byType(MaterialApp)));
    }
  });
  await tester.pumpAndSettle();
  if (name == 'client-detail-en') {
    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      final d = t.data;
    }
    final r132 = tester.getRect(find.text('132'));
    final chip = tester.getRect(find
        .ancestor(of: find.text('132'), matching: find.byType(Container))
        .first);
    {
    }
  }
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  if (height < 2000) {
    tester.view.physicalSize = const Size(728, 2600);
    await tester.pumpAndSettle();
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('goldens/$name-full.png'));
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 2));
}

void main() {
  late String token;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
    token = File('/tmp/coach_tok.txt').readAsStringSync().trim();
    expect(token, isNotEmpty, reason: 'the coach token must be on disk');
  });

  testWidgets('client details, English', (tester) async {
    final repo = ApiClientsRepository(
        ApiClient(tokenStore: _Store(token), baseUrl: _base));
    final controller = ClientDetailCubit(repo, _clientId);
    await tester.runAsync(() => controller.load());
    expect(controller.detail, isNotNull, reason: 'live detail came back');
    final sp = controller.detail!.targets.startingPoint;
    await _shoot(
      tester,
      'client-detail-en',
      ClientDetailScreen(clientId: _clientId, controller: controller),
      const Locale('en'),
    );
  });

  testWidgets('client details, Arabic', (tester) async {
    final repo = ApiClientsRepository(
        ApiClient(tokenStore: _Store(token), baseUrl: _base));
    final controller = ClientDetailCubit(repo, _clientId);
    await tester.runAsync(() => controller.load());
    expect(controller.detail, isNotNull, reason: 'live detail came back');
    await _shoot(
      tester,
      'client-detail-ar',
      ClientDetailScreen(clientId: _clientId, controller: controller),
      const Locale('ar'),
    );
  });
}
