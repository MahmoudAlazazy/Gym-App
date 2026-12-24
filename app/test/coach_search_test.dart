import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/features/coaches/presentation/coach_search.dart';
import 'package:gym_app/features/coaches/presentation/widgets/coach_card.dart';

CoachCardData _card({String name = 'Ahmed', String role = 'Strength', String roleRaw = ''}) =>
    CoachCardData(
      name: name,
      role: role,
      roleRaw: roleRaw,
      rating: 4.8,
      reviews: '12',
      photoAsset: 'assets/images/coach1.jpg',
    );

void main() {
  test('a specialty becomes one chip even when two coaches share it', () {
    expect(scanSpecialties([_card(), _card(name: 'Omar')]), ['Strength']);
  });

  test('a sentence-shaped specialty stays off the chip row', () {
    final long = _card(role: 'Strength and conditioning for long distance runners');
    expect(scanSpecialties([long]), isEmpty);
  });

  test('an empty specialty is skipped', () {
    expect(scanSpecialties([_card(role: '  ')]), isEmpty);
  });

  test('an empty search keeps everyone', () {
    expect(coachMatchesQuery(_card(), '  '), isTrue);
  });

  test('a search finds the name, the label and the stored specialty', () {
    final card = _card(name: 'Ahmed', role: 'قوة', roleRaw: 'strength');
    expect(coachMatchesQuery(card, 'ahmed'), isTrue);
    expect(coachMatchesQuery(card, 'قوة'), isTrue);
    expect(coachMatchesQuery(card, 'strength'), isTrue);
    expect(coachMatchesQuery(card, 'yoga'), isFalse);
  });
}
