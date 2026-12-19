// Two captures from the running app against the live API: the exercise
// library as a grid of cards, and the week as a strip of days over the day's
// sessions. The account is the demo client, so the data is the real one.
//
//   flutter test tool/library_schedule_capture_test.dart --update-goldens
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/auth/data/datasources/auth_api_data_source.dart';
import 'package:gym_app/features/catalogue/data/datasources/api_catalogue_data_source.dart';
import 'package:gym_app/features/catalogue/data/repositories/catalogue_repository_impl.dart';
import 'package:gym_app/features/catalogue/domain/usecases/browse_catalogue.dart';
import 'package:gym_app/features/catalogue/presentation/screens/all_exercises_screen.dart';
import 'package:gym_app/features/plan/data/datasources/api_week_plan_data_source.dart';
import 'package:gym_app/features/plan/data/repositories/week_plan_repository_impl.dart';
import 'package:gym_app/features/plan/domain/usecases/load_week_plan.dart';
import 'package:gym_app/features/plan/presentation/screens/weekly_schedule_screen.dart';
import 'package:gym_app/features/plan/presentation/week_plan_controller.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

const _base = 'https://fitclub-api-9nnt.onrender.com';
const _email = 'demo.client1@fitclub-demo.test';
const _password = 'Demo!2026';


/// Serves saved bytes for the stills the grid asks for. The test binding blocks
/// network images, so each still is fetched once for real and then handed to
/// the image loader from memory: what shows on the card is the catalogue's own
/// picture, at the size the app draws it.
class _StillsClient implements HttpClient {
  _StillsClient(this.bytes);

  final Map<String, List<int>> bytes;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      _StillsRequest(bytes[url.toString()] ?? bytes.values.first);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _StillsRequest implements HttpClientRequest {
  _StillsRequest(this.bytes);

  final List<int> bytes;

  @override
  Future<HttpClientResponse> close() async => _StillsResponse(bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _StillsResponse extends Stream<List<int>> implements HttpClientResponse {
  _StillsResponse(this.bytes);

  final List<int> bytes;

  @override
  int get statusCode => 200;

  @override
  int get contentLength => bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(void Function(List<int> event)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream<List<int>>.value(bytes).listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Future<List<int>> _download(String url) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(Uri.parse(url));
    final response = await request.close();
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  } finally {
    client.close(force: true);
  }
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
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await iconLoader.load();
  }
  await load('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-700.ttf',
    'assets/fonts/BarlowCondensed-800.ttf',
  ]);
  await load('Cairo', [
    'assets/fonts/Cairo-400.ttf',
    'assets/fonts/Cairo-600.ttf',
    'assets/fonts/Cairo-700.ttf',
  ]);
}

Future<void> _shoot(WidgetTester tester, String name, Widget child) async {
  tester.view.physicalSize = const Size(720, 1560);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  final app = MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: child,
  );
  // The screen's own read runs in initState, and a real request cannot finish
  // under the fake clock: pump it inside runAsync so the live data lands.
  await tester.runAsync(() async {
    HttpOverrides.global = null;
    await tester.pumpWidget(app);
    await Future<void>.delayed(const Duration(seconds: 6));
  });
  await tester.pump();
  // The stills are network images: decode them here, where real async work is
  // allowed, then paint the frame that has them.
  // Fill the image cache here, where real async work is allowed, then paint
  // the frame that has the pictures.
  final ctx = tester.element(find.byType(Scaffold).first);
  final urls = <String>{};
  void collect(Element el) {
    final w = el.widget;
    if (w is Image && w.image is NetworkImage) {
      urls.add((w.image as NetworkImage).url);
    }
    el.visitChildren(collect);
  }
  collect(ctx);
  final saved = <String, List<int>>{};
  await tester.runAsync(() async {
    for (final url in urls) {
      try {
        saved[url] = await _download(url);
      } catch (_) {
        // A still that will not download is left out; the card keeps its place.
      }
    }
  });
  if (saved.isNotEmpty) {
    debugNetworkImageHttpClientProvider = () => _StillsClient(saved);
    addTearDown(() => debugNetworkImageHttpClientProvider = null);
    imageCache.clear();
    imageCache.clearLiveImages();
  }
  // A fresh mount: the images the first pass asked for were answered by the
  // test binding, and only a new element asks again — now of the saved bytes.
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(app);
  final fresh = tester.element(find.byType(Scaffold).first);
  await tester.runAsync(() async {
    for (final url in saved.keys) {
      await Future.any<void>([
        precacheImage(NetworkImage(url), fresh).catchError((Object _) {}),
        Future<void>.delayed(const Duration(seconds: 4)),
      ]);
    }
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

late ApiClient _api;

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    // The test binding answers every image request with a 400 so a suite never
    // touches the network. These captures are of the live app, so the stills
    // are fetched for real.
    debugNetworkImageHttpClientProvider = () => HttpClient();
    await _loadFonts();
    // One sign-in for both captures: the API rate-limits repeated attempts.
    final tokens = InMemoryTokenStore();
    _api = ApiClient(tokenStore: tokens, baseUrl: _base);
    await AuthApiDataSource(_api, tokens).signIn(email: _email, password: _password);
  });

  testWidgets('live: the library grid', (tester) async {
    final browse = BrowseCatalogue(CatalogueRepositoryImpl(
        ApiCatalogueDataSource(CachedApiClient(_api))));
    await _shoot(
        tester,
        'live-library-grid',
        AllExercisesScreen(browse: browse, pageSize: 6, onOpen: (_) {}));
  });

  testWidgets('live: the week schedule', (tester) async {
    final load =
        LoadWeekPlan(WeekPlanRepositoryImpl(ApiWeekPlanDataSource(CachedApiClient(_api))));
    // Open on a day that actually has a session, so the cards are the real ones.
    DateTime? day;
    await tester.runAsync(() async {
      final plan = await load(today: DateTime.now());
      final withSession = plan?.sessions.where((s) => s.workoutId != null).toList();
      if (withSession != null && withSession.isNotEmpty) {
        day = withSession.first.date;
      }
    });
    await _shoot(
        tester,
        'live-week-schedule',
        WeeklyScheduleScreen(
          controller: WeekPlanController(load, clock: () => day ?? DateTime.now()),
          clock: () => day ?? DateTime.now(),
        ));
  });
}
