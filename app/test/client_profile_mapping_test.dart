// What the coach's client screen shows for a client, from his goal profile row.
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/features/coach_clients/domain/entities/coach_client.dart';
import 'package:gym_app/features/coach_clients/presentation/screens/client_detail_screen.dart';
import 'package:gym_app/features/onboarding/domain/entities/goal_profile.dart';

GoalProfile _answers({bool complete = true}) => GoalProfile(
      createdAt: DateTime(2026, 12, 10),
      completedAt: complete ? DateTime(2026, 12, 10) : null,
      answers: GoalAnswers(
        goal: FitnessGoal.loseWeight,
        weightKg: 92.4,
        heightCm: 180,
        age: 31,
        experience: ExperienceLevel.beginner,
        daysPerWeek: 3,
        environment: TrainingEnvironment.home,
        preferredTime: 'morning',
        complete: complete,
      ),
    );

void main() {
  test('a client with answers shows them in words, not database spellings', () {
    final profile = ClientProfile.fromClient(
      CoachClient(id: 'c1', fullName: 'Omar Hassan', goalProfile: _answers()),
    );
    expect(profile.name, 'Omar Hassan');
    expect(profile.goal, 'Lose weight');
    expect(profile.level, 'Beginner');
    expect(profile.place, 'At home');
    expect(profile.daysPerWeek, 3);
    expect(profile.weightKg, 92);
    expect(profile.heightCm, 180);
    expect(profile.age, 31);
    expect(profile.preferredTime, 'Morning');
    expect(profile.hasAnswers, isTrue);
    expect(profile.isComplete, isTrue);
  });

  test('a client with no row says so instead of showing empty answers', () {
    final profile = ClientProfile.fromClient(
      const CoachClient(id: 'c2', fullName: 'Sara Adel'),
    );
    expect(profile.hasAnswers, isFalse);
    expect(profile.goal, isNull);
    expect(profile.daysPerWeek, isNull);
  });

  test('a draft says he has not finished, and keeps what he did answer', () {
    final profile = ClientProfile.fromClient(
      CoachClient(id: 'c3', fullName: 'Hany', goalProfile: _answers(complete: false)),
    );
    expect(profile.hasAnswers, isTrue);
    expect(profile.isComplete, isFalse);
    expect(profile.goal, 'Lose weight');
  });

  test('a client with no name is not given one', () {
    final profile = ClientProfile.fromClient(const CoachClient(id: 'c4'));
    expect(profile.name, 'Unnamed client');
  });
}
