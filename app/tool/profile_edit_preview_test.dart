// Previews for the editable profile, drawn from the real screen so what he
// approves is what ships. Run with:
//
//   flutter test tool/profile_edit_preview_test.dart --update-goldens
//
// and the PNGs land in tool/goldens/.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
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
  await load('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-700.ttf',
    'assets/fonts/BarlowCondensed-800.ttf',
  ]);
  await load('Cairo', [
    'assets/fonts/Cairo-400.ttf',
    'assets/fonts/Cairo-600.ttf',
    'assets/fonts/Cairo-700.ttf',
  ]);
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
  }
}

class _Auth implements AuthRepository {
  _Auth(this.user);

  AppUser user;

  @override
  Future<AppUser?> currentUser() async => user;

  @override
  Future<AppUser> updateProfile({String? fullName, String? phone}) async {
    user = AppUser(
      id: user.id,
      role: user.role,
      fullName: fullName ?? user.fullName,
      phone: (phone == null || phone.isEmpty) ? null : phone,
      avatarUrl: user.avatarUrl,
    );
    return user;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Memberships implements MembershipRepository {
  @override
  Future<MembershipOffers> load() async => const MembershipOffers(
        plans: [],
        coachName: 'Ahmed Shawky',
        active: ActiveMembership(
          planName: '3 Months',
          priceMinor: 120000,
          intervalMonths: 3,
          status: 'active',
          coachName: 'Ahmed Shawky',
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Avatars implements AvatarRepository {
  @override
  Future<String> upload(
          {required Uint8List bytes, required String extension}) async =>
      'https://example.test/avatar.jpg';

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProfileController _controller({required bool editable}) {
  final auth = _Auth(const AppUser(
    id: 'client-1',
    role: UserRole.client,
    fullName: 'Mahmoud Mohamed',
    phone: '01023117751',
  ));
  return ProfileController(
    loadCurrentUser: LoadCurrentUser(auth),
    loadOffers: LoadMembershipOffers(_Memberships()),
    avatarRepository: _Avatars(),
    updateProfile: editable ? UpdateProfile(auth) : null,
  );
}

Future<void> _mount(WidgetTester tester, ProfileController controller,
    {Locale locale = const Locale('en')}) async {
  tester.view.physicalSize = const Size(824, 2860);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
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
      onSignOut: () async {},
    ),
  ));
  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> _shoot(WidgetTester tester, String name) async {
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('preview: profile today, values are text', (tester) async {
    await _mount(tester, _controller(editable: false));
    await _shoot(tester, 'pv-profile-current');
  });

  testWidgets('preview: profile, fields ready and Update waiting',
      (tester) async {
    await _mount(tester, _controller(editable: true));
    await _shoot(tester, 'pv-profile-edit-idle');
  });

  testWidgets('preview: profile, a change made so Update is live',
      (tester) async {
    await _mount(tester, _controller(editable: true));
    await tester.enterText(find.byType(TextField).first, 'Mahmoud Azazy');
    await tester.pump();
    await _shoot(tester, 'pv-profile-edit-typed');
  });

  testWidgets('preview: profile, saved', (tester) async {
    await _mount(tester, _controller(editable: true));
    await tester.enterText(find.byType(TextField).first, 'Mahmoud Azazy');
    await tester.pump();
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();
    await _shoot(tester, 'pv-profile-edit-saved');
  });

  testWidgets('preview: profile, saved, in Arabic', (tester) async {
    await _mount(tester, _controller(editable: true),
        locale: const Locale('ar'));
    await tester.enterText(find.byType(TextField).first, 'Mahmoud Azazy');
    await tester.pump();
    await tester.tap(find.text('تحديث'));
    await tester.pumpAndSettle();
    await _shoot(tester, 'pv-profile-edit-saved-ar');
  });
}
