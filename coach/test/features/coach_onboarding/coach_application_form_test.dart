import 'package:fit_club_coach/features/coach_onboarding/domain/coach_application_form.dart';
import 'package:flutter_test/flutter_test.dart';

/// The three steps' rules, out of the screen.
void main() {
  CoachApplicationForm filled() => CoachApplicationForm()
    ..fullName = 'Omar Hany'
    ..email = 'omar@fitclub.app'
    ..phone = '01000000000'
    ..dateOfBirth = DateTime(1994, 4, 2)
    ..country = 'EG';

  test('step one needs a name, an email, a phone, a birth date and a country', () {
    final form = filled();
    expect(form.canAdvanceFrom(0), isTrue);

    expect((filled()..phone = '  ').canAdvanceFrom(0), isFalse);
    expect((filled()..dateOfBirth = null).canAdvanceFrom(0), isFalse);
    expect((filled()..country = null).canAdvanceFrom(0), isFalse);
  });

  test('step two needs a speciality and years that read as a number', () {
    final form = filled()..yearsExperience = '3';
    expect(form.canAdvanceFrom(1), isFalse, reason: 'no speciality yet');

    form.specialities = {'strength'};
    expect(form.canAdvanceFrom(1), isTrue);

    // Zero years is a real answer for a newly certified coach.
    expect((filled()..specialities = {'strength'}..yearsExperience = '0').canAdvanceFrom(1), isTrue);
    expect((filled()..specialities = {'strength'}..yearsExperience = 'three').canAdvanceFrom(1), isFalse);
  });

  test('the last step needs the verification document', () {
    final form = filled()..specialities = {'strength'};
    expect(form.canAdvanceFrom(2), isFalse);

    form.verificationPath = '/docs/cert.pdf';
    expect(form.canAdvanceFrom(2), isTrue);
  });

  test('the stored application is trimmed, and years that do not parse are null', () {
    final application = (filled()
          ..specialities = {'strength'}
          ..yearsExperience = 'not a number'
          ..certifications = '  ACE  ')
        .toApplication();

    expect(application.fullName, 'Omar Hany');
    expect(application.certifications, 'ACE');
    expect(application.yearsExperience, isNull);
    expect(application.specialities, ['strength']);
  });
}
