import 'dart:typed_data';

import 'package:fit_club_coach/core/services/document_picker.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/coach_onboarding/data/coach_application_repository.dart';
import 'package:fit_club_coach/features/coach_onboarding/domain/entities/coach_application.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/coach_application_flow.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/frozen_clock.dart';

/// The coach registration is gated on the whole flow: no account until the last
/// step is submitted, and the create call counted at the repository - the same
/// place the API would see it.

class _Recording implements CoachApplicationRepository {
  _Recording({this.hasSession = false});

  @override
  final bool hasSession;

  final List<String> verified = <String>[];

  int created = 0;
  int uploads = 0;
  int saves = 0;
  int submits = 0;
  CoachApplication? stored;

  @override
  Future<CoachApplication?> loadMine() async => null;

  @override
  Future<void> save(CoachApplication application) async {
    saves++;
    stored = application;
  }

  @override
  Future<void> submit() async {
    submits++;
  }

  @override
  Future<String> uploadDocument({required List<int> bytes, required String extension}) async {
    uploads++;
    return 'https://cdn.test/docs/1.$extension';
  }

  @override
  Future<bool> createAccount({required String email, required String password}) async {
    created++;
    return true;
  }

  @override
  Future<bool> verifyEmailCode(
      {required String email, required String code}) async {
    verified.add(code);
    return code == '123456';
  }

  @override
  Future<void> resendVerificationCode(String email) async {}
}

/// The same application with the document still to be chosen.
const _noDocument = CoachApplication(
  fullName: 'Mahmoud Mohamed',
  email: 'coach@example.test',
  phone: '01000000000',
  country: 'Egypt',
  specialities: ['Strength'],
  yearsExperience: 4,
  certifications: 'NASM',
  bio: 'مدرب قوة',
);

const _complete = CoachApplication(
  fullName: 'Mahmoud Mohamed',
  email: 'coach@example.test',
  phone: '01000000000',
  country: 'Egypt',
  specialities: ['Strength'],
  yearsExperience: 4,
  certifications: 'NASM',
  bio: 'مدرب قوة',
  verificationPath: 'https://cdn.test/docs/existing.pdf',
);

Widget _app(CoachApplicationRepository repository, {CoachApplication? initial, int step = 0}) =>
    MaterialApp(
      theme: AppTheme.dark,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: CoachApplicationFlow(
        repository: repository,
        initial: initial,
        initialStep: step,
        // A PDF: the screen draws a thumbnail for images, and a fake jpg would
        // not decode.
        pickDocument: () async => PickedDocument(
          name: 'receipt.pdf',
          extension: 'pdf',
          bytes: Uint8List.fromList(const [1, 2, 3]),
        ),
      ),
    );

Future<void> _tap(WidgetTester tester, String label) async {
  final finder = find.text(label);
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  freezeClock();
  testWidgets('the account form creates nobody, it only carries on', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repository = _Recording();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'coach@example.test');
    await tester.enterText(find.byType(TextField).at(1), 'Str0ngPassw0rd');
    await _tap(tester, 'Continue');

    expect(repository.created, 0, reason: 'abandoning at step 1 leaves no coach account');
    expect(find.text('Coach Registration'), findsOneWidget);
  });

  testWidgets('the last step creates exactly one account, then uploads and submits', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repository = _Recording();
    await tester.pumpWidget(_app(repository, initial: _noDocument, step: 2));
    await tester.pumpAndSettle();

    // Step 0 of the flow is still the account form: the details wait here.
    await tester.enterText(find.byType(TextField).at(0), 'coach@example.test');
    await tester.enterText(find.byType(TextField).at(1), 'Str0ngPassw0rd');
    await _tap(tester, 'Continue');
    expect(repository.created, 0, reason: 'moving to the last step creates nobody');

    // He picks his document: the bytes stay on the phone for now.
    await _tap(tester, 'Upload the receipt photo');
    expect(repository.uploads, 0, reason: 'nothing is uploaded before the account exists');
    expect(repository.created, 0);

    // The last step: one account, then the upload, then the application.
    await _tap(tester, 'Submit for review');

    expect(repository.created, 1, reason: 'one finished application, one account');
    expect(repository.uploads, 1);
    expect(repository.saves, 1);
    expect(repository.submits, 1);
    expect(repository.stored?.verificationPath, 'https://cdn.test/docs/1.pdf',
        reason: 'the picked document is uploaded at the end and its URL stored');
    expect(find.text('Coach Registration'), findsNothing);
  });

  testWidgets('with a session the flow never creates an account', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repository = _Recording(hasSession: true);
    await tester.pumpWidget(_app(repository, initial: _complete, step: 2));
    await tester.pumpAndSettle();

    await _tap(tester, 'Submit for review');

    expect(repository.created, 0);
    expect(repository.saves, 1);
    expect(repository.submits, 1);
  });
}
