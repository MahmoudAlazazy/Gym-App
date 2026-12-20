import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/ui/widgets/primary_button.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/profile/presentation/profile_controller.dart';
import 'package:gym_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// An account that can be saved, and remembers what it was asked to save.
class _Auth implements AuthRepository {
  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {}

  _Auth({this.error});

  final Object? error;
  String? savedName;
  String? savedPhone;

  @override
  Future<AppUser?> currentUser() async => const AppUser(
        id: 'client-1',
        role: UserRole.client,
        fullName: 'Mahmoud Mohamed',
        phone: '01023117751',
      );

  @override
  Future<AppUser> updateProfile({String? fullName, String? phone}) async {
    if (error != null) throw error!;
    savedName = fullName;
    savedPhone = phone;
    return AppUser(
      id: 'client-1',
      role: UserRole.client,
      fullName: fullName,
      phone: (phone == null || phone.isEmpty) ? null : phone,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ProfileController _controller(_Auth auth) => ProfileController(
      loadCurrentUser: LoadCurrentUser(auth),
      updateProfile: UpdateProfile(auth),
    );

Future<void> _pump(WidgetTester tester, ProfileController controller,
    {Locale locale = const Locale('en')}) async {
  tester.view.physicalSize = const Size(672, 1960);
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
  await tester.pump();
}

PrimaryButton _button(WidgetTester tester) =>
    tester.widget<PrimaryButton>(find.byType(PrimaryButton));

void main() {
  group('the profile save', () {
    test('sends the name and the phone as they were typed, trimmed', () async {
      final auth = _Auth();
      final controller = _controller(auth);
      await controller.load();

      final ok = await controller.save(
          fullName: '  Mahmoud Azazy ', phone: ' 01000000000 ');

      expect(ok, isTrue);
      expect(auth.savedName, 'Mahmoud Azazy');
      expect(auth.savedPhone, '01000000000');
      expect(controller.name, 'Mahmoud Azazy');
      expect(controller.saved, isTrue);
    });

    test('a cleared phone is sent as empty, which the API stores as no number',
        () async {
      final auth = _Auth();
      final controller = _controller(auth);
      await controller.load();

      await controller.save(fullName: 'Mahmoud Mohamed', phone: '');

      expect(auth.savedPhone, '');
      expect(controller.phone, isNull);
    });

    test('a failed save says what kind of failure it was, and is not a success',
        () async {
      final controller = _controller(
        _Auth(error: const AppException('offline', code: 'network')),
      );
      await controller.load();

      final ok = await controller.save(fullName: 'Mahmoud Azazy', phone: '');

      expect(ok, isFalse);
      expect(controller.saved, isFalse);
      expect(controller.saveProblem, 'network');
    });

    test('a value the server refused reads as a validation problem', () async {
      final controller = _controller(
        _Auth(
            error: const AppException('Some fields are not valid.',
                code: 'validation_failed')),
      );
      await controller.load();

      await controller.save(fullName: 'x', phone: '');

      expect(controller.saveProblem, 'invalid');
    });

    test('a new edit clears the saved line', () async {
      final controller = _controller(_Auth());
      await controller.load();
      await controller.save(fullName: 'Mahmoud Azazy', phone: '');
      expect(controller.saved, isTrue);

      controller.clearSaved();

      expect(controller.saved, isFalse);
    });
  });

  group('the rules the button obeys', () {
    test('a name of spaces is not a name', () {
      expect(ProfileController.nameIsUsable('   '), isFalse);
      expect(ProfileController.nameIsUsable('Mahmoud'), isTrue);
      expect(ProfileController.nameIsUsable('x' * 121), isFalse);
    });

    test(
        'a phone is digits with an optional + and the usual separators, or empty',
        () {
      expect(ProfileController.phoneIsUsable(''), isTrue);
      expect(ProfileController.phoneIsUsable('01023117751'), isTrue);
      expect(ProfileController.phoneIsUsable('+20 102 311 7751'), isTrue);
      expect(ProfileController.phoneIsUsable('0102-311-7751'), isTrue);
      expect(ProfileController.phoneIsUsable('call me'), isFalse);
      expect(ProfileController.phoneIsUsable('12'), isFalse);
    });
  });

  group('the profile screen', () {
    testWidgets('the Update button waits for a real edit', (tester) async {
      final controller = _controller(_Auth());
      await _pump(tester, controller);

      expect(find.text('Update'), findsOneWidget);
      expect(_button(tester).onPressed, isNull);

      await tester.enterText(find.byType(TextField).first, 'Mahmoud Azazy');
      await tester.pump();

      expect(_button(tester).onPressed, isNotNull);
    });

    testWidgets('typing the same value back is not an edit', (tester) async {
      final controller = _controller(_Auth());
      await _pump(tester, controller);

      await tester.enterText(find.byType(TextField).first, 'Mahmoud Mohamed ');
      await tester.pump();

      expect(_button(tester).onPressed, isNull);
    });

    testWidgets('a save says so, and the fields show what the server kept',
        (tester) async {
      final auth = _Auth();
      final controller = _controller(auth);
      await _pump(tester, controller);

      await tester.enterText(find.byType(TextField).first, '  Mahmoud Azazy  ');
      await tester.pump();
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();

      expect(find.text('Saved.'), findsOneWidget);
      expect(auth.savedName, 'Mahmoud Azazy');
      expect(_button(tester).onPressed, isNull);
    });

    testWidgets('a phone that is not a phone is refused before it is sent',
        (tester) async {
      final auth = _Auth();
      final controller = _controller(auth);
      await _pump(tester, controller);

      await tester.enterText(find.byType(TextField).at(1), 'call me');
      await tester.pump();

      expect(find.text('Enter a phone number, or leave it empty.'),
          findsOneWidget);
      expect(_button(tester).onPressed, isNull);
      expect(auth.savedPhone, isNull);
    });

    testWidgets('a save that fails says nothing was saved, in Arabic too',
        (tester) async {
      final controller = _controller(
        _Auth(error: const AppException('offline', code: 'network')),
      );
      await _pump(tester, controller, locale: const Locale('ar'));

      await tester.enterText(find.byType(TextField).first, 'Mahmoud Azazy');
      await tester.pump();
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();

      // ScriptText isolates the non-Arabic runs, so the line is matched by its
      // Arabic words rather than by an exact copy of the string.
      expect(find.textContaining('مش قادرين نوصل للسيرفر'), findsOneWidget);
      expect(find.text('تحديث'), findsOneWidget);
    });
  });
}
