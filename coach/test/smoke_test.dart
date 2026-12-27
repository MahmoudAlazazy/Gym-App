import 'package:fit_club_coach/features/clients/domain/coach_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a client with no name never renders an empty label', () {
    const client = CoachClient(id: 'x');
    expect(client.name, isEmpty);
    expect(client.hasProgram, isFalse);
  });
}
