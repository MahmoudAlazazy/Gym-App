import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/ui/widgets/user_avatar.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/coach_onboarding/domain/entities/coach_application.dart';
import 'package:gym_app/features/coach_onboarding/domain/repositories/coach_application_repository.dart';
import 'package:gym_app/features/coach_onboarding/domain/usecases/load_my_coach_application.dart';
import 'package:gym_app/features/coaches/domain/entities/coach.dart';
import 'package:gym_app/features/coaches/domain/repositories/coach_directory_repository.dart';
import 'package:gym_app/features/coaches/domain/usecases/load_coaches.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/domain/repositories/membership_repository.dart';
import 'package:gym_app/features/memberships/domain/usecases/load_membership_offers.dart';
import 'package:gym_app/features/profile/domain/repositories/avatar_repository.dart';
import 'package:gym_app/features/profile/presentation/profile_controller.dart';
import 'package:gym_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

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

/// A profile page, rendered from the real controller with fake readers.
///
/// Two things this pins: a coach and a client are different pages rather than
/// one page with a different name, and a person with no photo gets his initial
/// rather than a grey block. The photo case is a real image served to
/// Image.network, so the shot shows what a phone shows.

/// Serves a real photo to Image.network inside the test.
class _PhotoHttp extends HttpOverrides {
  _PhotoHttp(this.bytes);
  final Uint8List bytes;

  @override
  HttpClient createHttpClient(SecurityContext? context) => _PhotoClient(bytes);
}

class _PhotoClient implements HttpClient {
  // Every other member is unused; the image only needs getUrl and close.
  _PhotoClient(this.bytes);
  final Uint8List bytes;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _PhotoRequest(bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _PhotoRequest implements HttpClientRequest {
  _PhotoRequest(this.bytes);
  final Uint8List bytes;

  @override
  Future<HttpClientResponse> close() async => _PhotoResponse(bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _PhotoResponse implements HttpClientResponse {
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
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream<List<int>>.fromIterable([bytes]).listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Auth implements AuthRepository {
  _Auth(this.user);
  final AppUser user;

  @override
  Future<AppUser?> currentUser() async => user;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Applications implements CoachApplicationRepository {
  @override
  Future<CoachApplication?> mine() async => const CoachApplication(
        fullName: 'Ahmed Khaled',
        email: 'ahmed@example.com',
        phone: '01023117751',
        country: 'Egypt',
        specialities: ['Strength', 'Conditioning'],
        yearsExperience: 8,
        certifications: 'NSCA-CSCS',
        verificationPath: 'user/id.pdf',
        status: CoachApplicationStatus.approved,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Directory implements CoachDirectoryRepository {
  @override
  Future<Coach?> byId(String id) async => const Coach(
        id: 'coach-1',
        headline: 'Strength coach',
        displayName: 'Ahmed Khaled',
        specialty: 'Strength',
        yearsExperience: 8,
        priceMinor: 129900,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Memberships implements MembershipRepository {
  @override
  Future<MembershipOffers> load() async => const MembershipOffers(
        plans: [],
        coachName: 'Ahmed Khaled',
        active: ActiveMembership(
          planName: 'Pro',
          priceMinor: 129900,
          intervalMonths: 3,
          status: 'active',
          coachName: 'Ahmed Khaled',
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Avatars implements AvatarRepository {
  @override
  Future<String> upload({required Uint8List bytes, required String extension}) async =>
      'https://example.test/avatar.jpg';

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProfileController _controller({required bool coach, required bool photo}) =>
    ProfileController(
      loadCurrentUser: LoadCurrentUser(_Auth(AppUser(
        id: coach ? 'coach-1' : 'client-1',
        role: coach ? UserRole.coach : UserRole.client,
        fullName: coach ? 'Ahmed Khaled' : 'Mahmoud Mohamed',
        phone: '01023117751',
        avatarUrl: photo ? 'https://example.test/avatar.jpg?v=1' : null,
      ))),
      loadMyApplication: LoadMyCoachApplication(_Applications()),
      loadCoach: LoadCoach(_Directory()),
      loadOffers: LoadMembershipOffers(_Memberships()),
      avatarRepository: _Avatars(),
    );

void main() {
  setUpAll(_loadFonts);

  for (final coach in [false, true]) {
    for (final photo in [true, false]) {
      for (final locale in [const Locale('en'), const Locale('ar')]) {
        final label = '${coach ? 'coach' : 'client'}-${photo ? 'photo' : 'nophoto'}'
            '-${locale.languageCode}';
        testWidgets('profile, $label', (tester) async {
          final photoBytes = File('assets/images/avatar.jpg').readAsBytesSync();
          HttpOverrides.global = _PhotoHttp(photoBytes);
          addTearDown(() => HttpOverrides.global = null);

          tester.view.physicalSize = const Size(672, 1960);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(tester.view.reset);

          final controller = _controller(coach: coach, photo: photo);
          await controller.load();

          await tester.pumpWidget(MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark,
            locale: locale,
            supportedLocales: const [Locale('en'), Locale('ar')],
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: ProfileScreen(
              controller: controller,
              onOpenFormCheck: () {},
              onOpenMemberships: () {},
              onSignOut: () async {},
            ),
          ));
          // The photo decodes asynchronously, so the frame is pumped twice.
          await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 120));
          });
          await tester.pump();
          // What the page is, not just what it looks like.
          expect(find.text(coach ? 'COACHING DETAILS' : 'YOUR COACH'),
              locale.languageCode == 'en' ? findsOneWidget : findsNothing);
          expect(find.byType(UserAvatar), findsWidgets);
          await expectLater(find.byType(MaterialApp),
              matchesGoldenFile('goldens/profile-$label.png'));
        });
      }
    }
  }
}
