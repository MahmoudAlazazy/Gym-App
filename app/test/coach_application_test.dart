// The rules around writing a coach application, tested without a database.
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/coach_onboarding/data/datasources/coach_application_remote_data_source.dart';
import 'package:gym_app/features/coach_onboarding/data/repositories/coach_application_repository_impl.dart';
import 'package:gym_app/features/coach_onboarding/domain/entities/coach_application.dart';
import 'package:gym_app/features/coach_onboarding/domain/usecases/submit_coach_application.dart';
import 'package:gym_app/features/coach_onboarding/presentation/coach_application_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A data source that fails the way the backend fails, so the repository's
/// translation can be checked without a network.
class _ThrowingSource implements CoachApplicationRemoteDataSource {
  _ThrowingSource(this.error);

  final Object error;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw error;
}

class _SilentSource implements CoachApplicationRemoteDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) async {}
}

const _complete = CoachApplication(
  fullName: 'Ahmed Khaled',
  email: 'ahmed@example.com',
  phone: '01023117751',
  country: 'Egypt',
  specialities: ['Strength'],
  yearsExperience: 6,
  bio: 'Ten years coaching.',
  verificationPath: 'user/doc.pdf',
);

void main() {
  group('the row the app writes', () {
    final row = coachApplicationRow(
        _complete.copyWith(dateOfBirth: DateTime(1996, 4, 18)), 'user-1');

    test('matches the columns 16-coach-applications.sql creates', () {
      expect(row.keys.toSet(), {
        'user_id',
        'full_name',
        'email',
        'phone',
        'date_of_birth',
        'country',
        'specialities',
        'years_experience',
        'certifications',
        'bio',
        'verification_path',
      });
    });

    test('never carries a status the client is not allowed to set', () {
      expect(row.containsKey('status'), isFalse);
      expect(row.containsKey('submitted_at'), isFalse);
      expect(row.containsKey('reviewed_at'), isFalse);
      expect(row.containsKey('reviewed_by'), isFalse);
    });

    test('sends the date of birth as a plain yyyy-mm-dd date', () {
      expect(row['date_of_birth'], '1996-04-18');
    });
  });

  group('a failure is never silent', () {
    test('a row-level-security refusal arrives as a readable AppException',
        () async {
      final repo = CoachApplicationRepositoryImpl(_ThrowingSource(
          const PostgrestException(
              message: 'new row violates row-level security policy',
              code: '42501')));
      await expectLater(
        repo.save(_complete),
        throwsA(isA<AppException>()
            .having((e) => e.code, 'code', '42501')
            .having((e) => e.message, 'message', contains('row-level security'))),
      );
    });

    test('a storage refusal keeps its own code', () async {
      final repo = CoachApplicationRepositoryImpl(
          _ThrowingSource(const StorageException('The resource already exists')));
      await expectLater(
        repo.uploadVerification(bytes: const [1, 2], extension: 'pdf'),
        throwsA(isA<AppException>().having((e) => e.code, 'code', 'storage')),
      );
    });

    test('a successful write does not throw', () async {
      final repo = CoachApplicationRepositoryImpl(_SilentSource());
      await repo.save(_complete);
      await repo.submit();
    });
  });

  group('submitting', () {
    test('refuses an incomplete application before touching the backend',
        () async {
      final repo = CoachApplicationRepositoryImpl(_SilentSource());
      const incomplete = CoachApplication(fullName: 'Ahmed');
      await expectLater(
        SubmitCoachApplication(repo).submit(incomplete),
        throwsA(
            isA<AppException>().having((e) => e.code, 'code', 'incomplete')),
      );
    });

    test('a complete application is saved and then submitted', () async {
      final repo = CoachApplicationRepositoryImpl(_SilentSource());
      await SubmitCoachApplication(repo)
          .submit(_complete.copyWith(dateOfBirth: DateTime(1996, 4, 18)));
    });
  });
  group('the flow controller', () {
    test('starts on the intro and opens the form', () {
      final c = CoachApplicationController(null);
      expect(c.page, 0);
      c.openRegistration();
      expect(c.page, 1);
    });

    test('with no backend it reports demo and never reaches success', () async {
      final c = CoachApplicationController(null);
      c.openRegistration();
      final ok = await c.submit(_complete.copyWith(dateOfBirth: DateTime(1996, 4, 18)));
      expect(ok, isFalse);
      expect(c.page, 1);
      expect(c.error, CoachFlowError.demo);
    });

    test('an incomplete application stops on the form with the incomplete code',
        () async {
      final c = CoachApplicationController(
          SubmitCoachApplication(CoachApplicationRepositoryImpl(_SilentSource())));
      c.openRegistration();
      final ok = await c.submit(const CoachApplication(fullName: 'Ahmed'));
      expect(ok, isFalse);
      expect(c.page, 1);
      expect(c.error, CoachFlowError.incomplete);
    });

    test('a backend refusal keeps the provider message and stays on the form',
        () async {
      final c = CoachApplicationController(SubmitCoachApplication(
          CoachApplicationRepositoryImpl(_ThrowingSource(
              const PostgrestException(
                  message: 'new row violates row-level security policy',
                  code: '42501')))));
      c.openRegistration();
      final ok = await c.submit(_complete.copyWith(dateOfBirth: DateTime(1996, 4, 18)));
      expect(ok, isFalse);
      expect(c.page, 1);
      expect(c.error, CoachFlowError.failed);
      expect(c.detail, contains('row-level security'));
    });

    test('a complete application moves to the success page', () async {
      final c = CoachApplicationController(
          SubmitCoachApplication(CoachApplicationRepositoryImpl(_SilentSource())));
      c.openRegistration();
      final ok = await c.submit(_complete.copyWith(dateOfBirth: DateTime(1996, 4, 18)));
      expect(ok, isTrue);
      expect(c.page, 2);
      expect(c.error, isNull);
    });
  });
}
