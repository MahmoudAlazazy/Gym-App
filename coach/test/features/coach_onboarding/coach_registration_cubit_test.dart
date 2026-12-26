import 'dart:typed_data';

import 'package:fit_club_coach/core/services/document_picker.dart';
import 'package:fit_club_coach/features/coach_onboarding/domain/entities/coach_application.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/coach_registration_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

StoredDocument _document() => StoredDocument(
      path: 'pending://degree.pdf',
      name: 'degree.pdf',
      bytes: Uint8List.fromList(const [1, 2, 3]),
      extension: 'pdf',
    );

/// Fills the first step, so a test can move on to the second.
void _fillPersonal(CoachRegistrationCubit cubit) {
  cubit
    ..setName('محمود')
    ..setEmail('coach@fit.club')
    ..setPhone('01000000000')
    ..setDateOfBirth(DateTime(1996, 4, 1))
    ..setCountry('Egypt');
}

void main() {
  test('opens on the step it was given', () async {
    final cubit = CoachRegistrationCubit();
    expect(cubit.state.step, 0);
    final second = CoachRegistrationCubit(initialStep: 1);
    expect(second.state.step, 1);
    await cubit.close();
    await second.close();
  });

  test('an application already started fills the form back in', () async {
    final cubit = CoachRegistrationCubit(
      initial: const CoachApplication(
        fullName: 'محمود',
        email: 'coach@fit.club',
        phone: '01000000000',
        specialities: ['Strength'],
        yearsExperience: 4,
        verificationPath: '/api/v1/uploads/degree.pdf',
      ),
    );
    expect(cubit.state.fullName, 'محمود');
    expect(cubit.state.specialities, {'Strength'});
    expect(cubit.state.yearsExperience, '4');
    expect(cubit.state.verificationPath, '/api/v1/uploads/degree.pdf');
    await cubit.close();
  });

  test('the address typed on the account screen arrives with it', () async {
    final cubit = CoachRegistrationCubit(initialEmail: 'coach@fit.club');
    expect(cubit.state.email, 'coach@fit.club');
    await cubit.close();
  });

  test('the first step needs a name, an address, a phone, a date and a country', () async {
    final cubit = CoachRegistrationCubit();
    expect(cubit.canAdvance, isFalse);
    cubit.setName('محمود');
    cubit.setEmail('coach@fit.club');
    cubit.setPhone('01000000000');
    expect(cubit.canAdvance, isFalse);
    cubit.setDateOfBirth(DateTime(1996, 4, 1));
    expect(cubit.canAdvance, isFalse);
    cubit.setCountry('Egypt');
    expect(cubit.canAdvance, isTrue);
    await cubit.close();
  });

  test('the second step needs one speciality and a number of years', () async {
    final cubit = CoachRegistrationCubit(initialStep: 1);
    expect(cubit.canAdvance, isFalse);
    cubit.toggleSpeciality('Strength');
    expect(cubit.canAdvance, isFalse);
    cubit.setYears('0');
    expect(cubit.canAdvance, isTrue);
    await cubit.close();
  });

  test('a speciality tapped twice comes back off', () async {
    final cubit = CoachRegistrationCubit(initialStep: 1);
    cubit.toggleSpeciality('Strength');
    expect(cubit.state.specialities, {'Strength'});
    cubit.toggleSpeciality('Strength');
    expect(cubit.state.specialities, isEmpty);
    await cubit.close();
  });

  test('the third step needs a document', () async {
    final cubit = CoachRegistrationCubit(initialStep: 2);
    expect(cubit.canAdvance, isFalse);
    await cubit.pickDocument(() async => _document(), errorText: (e) => '$e');
    expect(cubit.state.verificationPath, 'pending://degree.pdf');
    expect(cubit.state.documentName, 'degree.pdf');
    expect(cubit.state.picking, isFalse);
    expect(cubit.canAdvance, isTrue);
    await cubit.close();
  });

  test('a picker that could not open the file says which one failed', () async {
    final cubit = CoachRegistrationCubit(initialStep: 2);
    await cubit.pickDocument(
      () async => throw StateError('no such file'),
      errorText: (error) => 'that file would not open',
    );
    expect(cubit.state.picking, isFalse);
    expect(cubit.state.documentError, 'that file would not open');
    expect(cubit.canAdvance, isFalse);
    await cubit.close();
  });

  test('a picker that came back empty leaves the step where it was', () async {
    final cubit = CoachRegistrationCubit(initialStep: 2);
    await cubit.pickDocument(() async => null, errorText: (e) => '$e');
    expect(cubit.state.picking, isFalse);
    expect(cubit.state.verificationPath, isNull);
    expect(cubit.state.documentError, isNull);
    await cubit.close();
  });

  test('next stops at the last step and back at the first', () async {
    final cubit = CoachRegistrationCubit();
    cubit.back();
    expect(cubit.state.step, 0);
    cubit.next();
    cubit.next();
    expect(cubit.state.step, 2);
    cubit.next();
    expect(cubit.state.step, 2);
    cubit.back();
    expect(cubit.state.step, 1);
    await cubit.close();
  });

  test('the application it hands over is trimmed and drops empty optionals', () async {
    final cubit = CoachRegistrationCubit();
    _fillPersonal(cubit);
    cubit
      ..setName('  محمود  ')
      ..toggleSpeciality('Strength')
      ..setYears('4');
    final application = cubit.application;
    expect(application.fullName, 'محمود');
    expect(application.yearsExperience, 4);
    expect(application.specialities, ['Strength']);
    expect(application.certifications, '');
    await cubit.close();
  });
}
