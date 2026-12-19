import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/constants/coach_defaults.dart';
import 'package:gym_app/core/ui/widgets/coach_photo.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
import 'package:gym_app/features/home/domain/repositories/home_repository.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_controller.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// Every image request fails, which is what a dead avatar URL looks like.
class _DeadOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _DeadClient();
}

class _DeadClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _DeadRequest();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _DeadRequest implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() async => _DeadResponse();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Requests that never complete.
class _PendingOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _PendingClient();
}

class _PendingClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _PendingRequest();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _PendingRequest implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() => Completer<HttpClientResponse>().future;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _DeadResponse extends Stream<List<int>> implements HttpClientResponse {
  @override
  int get statusCode => 404;

  @override
  int get contentLength => 0;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      Stream<List<int>>.empty().listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// A client whose coach has an avatar URL that cannot be fetched.
class _HomeWithDeadPhoto implements HomeRepository {
  @override
  Future<HomeOverview> load({required DateTime today}) async =>
      const HomeOverview(
        firstName: 'Mahmoud',
        coach: CoachSummary(
          id: 'coach-1',
          name: 'Ahmed Shawky',
          headline: 'Strength & Muscle',
          avatarUrl: 'https://picsum.photos/seed/demo-coach-1/600/600',
        ),
        today: TodayWorkout(
          assignmentId: 'a1',
          workoutId: 'w1',
          title: 'Upper Body',
          durationMinutes: 60,
          exerciseCount: 6,
        ),
        progress:
            WeeklyProgress(completedDays: 3, targetDays: 4, streakDays: 12),
      );
}

Iterable<ImageProvider> _pictures(WidgetTester tester) sync* {
  for (final element in find.byType(Image).evaluate()) {
    yield (element.widget as Image).image;
  }
}

void main() {
  testWidgets("a coach photo that cannot load is drawn as the bundled artwork",
      (tester) async {
    HttpOverrides.global = _DeadOverrides();
    addTearDown(() => HttpOverrides.global = null);

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 200,
          height: 200,
          child: CoachPhoto(
              url: 'https://picsum.photos/seed/demo-coach-1/600/600'),
        ),
      ),
    ));
    // The network image has to fail before the fallback is built, and the asset
    // then needs its own frame to decode.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();

    final bundled = _pictures(tester).where((provider) {
      final resolved =
          provider is ResizeImage ? provider.imageProvider : provider;
      return resolved is AssetImage &&
          resolved.assetName == CoachDefaults.assetPath;
    });
    expect(bundled, isNotEmpty,
        reason:
            'a dead avatar URL has to fall back to the bundled artwork, not to nothing');
  });

  testWidgets('a photo that never arrives still leaves the artwork on screen',
      (tester) async {
    // A request that never answers is the case that made the home card empty:
    // neither the image nor an error had arrived when the frame was drawn.
    HttpOverrides.global = _PendingOverrides();
    addTearDown(() => HttpOverrides.global = null);

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 200,
          height: 200,
          child: CoachPhoto(
              url: 'https://picsum.photos/seed/demo-coach-1/600/600'),
        ),
      ),
    ));
    await tester.pump();
    final bundled = _pictures(tester).where((provider) {
      final resolved =
          provider is ResizeImage ? provider.imageProvider : provider;
      return resolved is AssetImage &&
          resolved.assetName == CoachDefaults.assetPath;
    });
    expect(bundled, isNotEmpty,
        reason: 'a photo still loading must not leave the frame empty');
  });

  testWidgets('a coach with no photo is drawn from the bundle straight away',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SizedBox(width: 200, height: 200, child: CoachPhoto(url: null)),
      ),
    ));
    await tester.pump();
    final bundled = _pictures(tester).where((provider) =>
        provider is AssetImage &&
        provider.assetName == CoachDefaults.assetPath);
    expect(bundled, isNotEmpty);
  });

  testWidgets('the home coach card draws the artwork when his photo is dead',
      (tester) async {
    HttpOverrides.global = _DeadOverrides();
    addTearDown(() => HttpOverrides.global = null);

    final controller = HomeController(LoadHomeOverview(_HomeWithDeadPhoto()));
    await tester.runAsync(controller.load);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData.dark(),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: HomeScreen(controller: controller, showTabBar: false),
    ));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();

    final bundled = _pictures(tester).where((provider) {
      final resolved =
          provider is ResizeImage ? provider.imageProvider : provider;
      return resolved is AssetImage &&
          resolved.assetName == CoachDefaults.assetPath;
    });
    expect(bundled, isNotEmpty,
        reason: 'the home coach card has to fall back to the bundled artwork');
  });
}
