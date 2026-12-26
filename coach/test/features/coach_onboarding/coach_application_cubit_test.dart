import 'dart:typed_data';

import 'package:fit_club_coach/core/services/document_picker.dart';
import 'package:fit_club_coach/features/coach_onboarding/data/coach_application_repository.dart';
import 'package:fit_club_coach/features/coach_onboarding/domain/entities/coach_application.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/coach_application_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// The repository the flow writes to, with the answers a test decides.
class _Repository implements CoachApplicationRepository {
  _Repository({
    this.signedIn = false,
    this.createsAccount = true,
    this.codeAccepted = true,
    this.failsOnSubmit = false,
  });

  bool signedIn;
  final bool createsAccount;
  bool codeAccepted;
  bool failsOnSubmit;

  String? createdEmail;
  String? createdPassword;
  String? uploadedExtension;
  CoachApplication? saved;
  int submits = 0;
  String? verifiedCode;

  @override
  bool get hasSession => signedIn;

  @override
  Future<CoachApplication?> loadMine() async => null;

  @override
  Future<void> save(CoachApplication application) async => saved = application;

  @override
  Future<void> submit() async {
    if (failsOnSubmit) throw StateError('the server said no');
    submits++;
  }

  @override
  Future<String> uploadDocument({
    required List<int> bytes,
    required String extension,
  }) async {
    uploadedExtension = extension;
    return '/api/v1/uploads/degree.$extension';
  }

  @override
  Future<bool> createAccount({required String email, required String password}) async {
    createdEmail = email;
    createdPassword = password;
    // A created account is a session, which is what the next submit needs.
    if (createsAccount) signedIn = true;
    return createsAccount;
  }

  @override
  Future<bool> verifyEmailCode({required String email, required String code}) async {
    verifiedCode = code;
    // Accepting the code is what makes the account real.
    if (codeAccepted) signedIn = true;
    return codeAccepted;
  }

  @override
  Future<void> resendVerificationCode(String email) async {}
}

const _application = CoachApplication(
  fullName: 'محمود',
  email: 'coach@fit.club',
  phone: '01000000000',
);

String _errorText(Object error) => 'could not send: $error';

void main() {
  test('with no account it opens on the account screen', () async {
    final cubit = CoachApplicationCubit(repository: _Repository());
    expect(cubit.state.page, 0);
    await cubit.close();
  });

  test('with an account it opens on the first step', () async {
    final cubit = CoachApplicationCubit(repository: _Repository(signedIn: true));
    expect(cubit.state.page, 1);
    await cubit.close();
  });

  test('what he typed is kept and the flow moves on, sending nothing', () async {
    final repository = _Repository();
    final cubit = CoachApplicationCubit(repository: repository);
    cubit.continueWithAccount('coach@fit.club', 'secret1');
    expect(cubit.state.email, 'coach@fit.club');
    expect(cubit.state.password, 'secret1');
    expect(cubit.state.page, 1);
    expect(repository.createdEmail, isNull);
    await cubit.close();
  });

  test('an application with no account yet waits for the emailed code', () async {
    final repository = _Repository(createsAccount: false);
    final cubit = CoachApplicationCubit(repository: repository)
      ..continueWithAccount('coach@fit.club', 'secret1');
    final message = await cubit.submit(_application, errorText: _errorText);
    expect(message, isNull);
    expect(repository.createdEmail, 'coach@fit.club');
    expect(cubit.state.page, 3);
    expect(cubit.state.pendingApplication, isNotNull);
    expect(repository.submits, 0);
    expect(cubit.state.busy, isFalse);
    await cubit.close();
  });

  test('a document is uploaded and its path saved on the application', () async {
    final repository = _Repository(signedIn: true);
    final cubit = CoachApplicationCubit(repository: repository)
      ..setDocument(StoredDocument(
        path: 'pending://degree.pdf',
        name: 'degree.pdf',
        bytes: Uint8List.fromList(const [1, 2, 3]),
        extension: 'pdf',
      ));
    final message = await cubit.submit(
      _application.copyWith(verificationPath: 'pending://degree.pdf'),
      errorText: _errorText,
    );
    expect(message, isNull);
    expect(repository.uploadedExtension, 'pdf');
    expect(repository.saved?.verificationPath, '/api/v1/uploads/degree.pdf');
    expect(repository.submits, 1);
    expect(cubit.state.page, 2);
    await cubit.close();
  });

  test('a local marker is never saved as if it were uploaded', () async {
    final repository = _Repository(signedIn: true);
    final cubit = CoachApplicationCubit(repository: repository);
    final message = await cubit.submit(
      _application.copyWith(verificationPath: 'pending://degree.pdf'),
      errorText: _errorText,
    );
    expect(message, isNotNull);
    expect(repository.saved, isNull);
    expect(repository.submits, 0);
    await cubit.close();
  });

  test('a submit the server refused comes back as a sentence, not a stack', () async {
    final repository = _Repository(signedIn: true, failsOnSubmit: true);
    final cubit = CoachApplicationCubit(repository: repository);
    final message = await cubit.submit(_application, errorText: _errorText);
    expect(message, startsWith('could not send:'));
    expect(cubit.state.busy, isFalse);
    expect(cubit.state.page, 1);
    await cubit.close();
  });

  test('a good code creates the account and sends the waiting application', () async {
    final repository = _Repository(createsAccount: false);
    final cubit = CoachApplicationCubit(repository: repository)
      ..continueWithAccount('coach@fit.club', 'secret1');
    await cubit.submit(_application, errorText: _errorText);
    final outcome = await cubit.verifyCode('123456', errorText: _errorText);
    expect(outcome.accepted, isTrue);
    expect(repository.verifiedCode, '123456');
    expect(repository.submits, 1);
    expect(cubit.state.pendingApplication, isNull);
    expect(cubit.state.page, 2);
    await cubit.close();
  });

  test('a refused code leaves the application waiting', () async {
    final repository = _Repository(createsAccount: false, codeAccepted: false);
    final cubit = CoachApplicationCubit(repository: repository)
      ..continueWithAccount('coach@fit.club', 'secret1');
    await cubit.submit(_application, errorText: _errorText);
    final outcome = await cubit.verifyCode('000000', errorText: _errorText);
    expect(outcome.accepted, isFalse);
    expect(cubit.state.pendingApplication, isNotNull);
    expect(cubit.state.page, 3);
    expect(repository.submits, 0);
    await cubit.close();
  });
}
