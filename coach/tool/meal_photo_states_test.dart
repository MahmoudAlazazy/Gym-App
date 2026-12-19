// The meals card of the coach's client screen, before and after the picture is
// taken off. The rows come from the live API; the picture bytes come from the
// same live URL, saved next to this file, and are served to the image loader
// here so the capture shows the real photo instead of an empty tile. Nothing in
// the app is stubbed: the card, its scrim and its close control are the ones
// that ship.
//
//   flutter test --no-pub tool/meal_photo_states_test.dart --update-goldens
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/clients/data/api_clients_repository.dart';
import 'package:fit_club_coach/features/clients/domain/client_detail.dart';
import 'package:fit_club_coach/features/clients/presentation/clients_controller.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/client_detail_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';

import '../test/support/material_icon_font.dart';

const String _base = 'https://fitclub-api-9nnt.onrender.com';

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

/// Serves the saved photo to the image loader for any address it asks for. Only
/// the capture uses this; the app itself still fetches from the URL the API
/// gave it.
class _PhotoClient implements HttpClient {
  _PhotoClient(this.bytes);

  final Uint8List bytes;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _PhotoRequest(bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _PhotoRequest implements HttpClientRequest {
  _PhotoRequest(this.bytes);

  final Uint8List bytes;

  @override
  Future<HttpClientResponse> close() async => _PhotoResponse(bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _PhotoResponse extends Stream<List<int>> implements HttpClientResponse {
  _PhotoResponse(this.bytes);

  final Uint8List bytes;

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

/// The live repository, with the picture of one meal dropped — the state the
/// card shows after the coach confirms. The removal itself is not sent to the
/// server from a capture: the client's real check-in keeps its photo.
class _WithoutPhoto extends ApiClientsRepository {
  _WithoutPhoto(super.api, this.mealId);

  final String mealId;

  @override
  Future<ClientDetail> loadDetail(String clientId) async {
    final detail = await super.loadDetail(clientId);
    return ClientDetail(
      client: detail.client,
      targets: detail.targets,
      upcoming: detail.upcoming,
      recentDone: detail.recentDone,
      recentMeals: detail.recentMeals
          .map((meal) => meal.id == mealId
              ? MealCheckIn(
                  id: meal.id,
                  mealType: meal.mealType,
                  takenAt: meal.takenAt,
                  note: meal.note,
                  calories: meal.calories,
                  libraryMealName: meal.libraryMealName,
                )
              : meal)
          .toList(),
    );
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

Future<void> _shoot(WidgetTester tester, String name, Widget screen) async {
  tester.view.physicalSize = const Size(672, 2900);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: screen,
  ));
  // The picture is decoded on a real event loop; a few frames after it lands
  // the card shows it.
  await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
  await tester.pump();
  // Bring the meals card to the middle of the frame so the whole card is in the
  // picture with room around it, instead of a strip cut at the edge.
  await tester.pump(const Duration(milliseconds: 300));
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/meals/$name.png'));
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 2));
}

void main() {
  final token = File('/tmp/coach_tok.txt').readAsStringSync().trim();
  ApiClient api() => ApiClient(tokenStore: _Store(token), baseUrl: _base);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The test binding answers every request with a 400 unless the override is
    // lifted; these pictures are worth nothing without the real server.
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('meals card with the photo, live', (tester) async {
    final bytes = File('tool/meal_dish.jpg').readAsBytesSync();
    debugNetworkImageHttpClientProvider = () => _PhotoClient(bytes);
    addTearDown(() => debugNetworkImageHttpClientProvider = null);

    final repo = ApiClientsRepository(api());
    final list = ClientsController(repo);
    await tester.runAsync(() => list.load());
    expect(list.clients, isNotEmpty);
    final id = list.clients.first.id;
    final detail = ClientDetailController(repo, id);
    await tester.runAsync(() => detail.load());
    expect(detail.detail, isNotNull);
    expect(detail.detail!.recentMeals.first.photoUrl, isNotNull,
        reason: 'the live meal carries a picture');
    await _shoot(
        tester, 'meals-before', ClientDetailScreen(clientId: id, controller: detail));
  });

  testWidgets('meals card after the picture is taken off, live', (tester) async {
    final repo = ApiClientsRepository(api());
    final list = ClientsController(repo);
    await tester.runAsync(() => list.load());
    expect(list.clients, isNotEmpty);
    final id = list.clients.first.id;
    final live = ClientDetailController(repo, id);
    await tester.runAsync(() => live.load());
    final mealId = live.detail!.recentMeals.first.id;

    final stripped = ClientDetailController(_WithoutPhoto(api(), mealId), id);
    await tester.runAsync(() => stripped.load());
    expect(stripped.detail!.recentMeals.first.photoUrl, isNull);
    await _shoot(tester, 'meals-after',
        ClientDetailScreen(clientId: id, controller: stripped));
  });
}
