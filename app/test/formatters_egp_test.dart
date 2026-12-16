import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/utils/formatters.dart';

/// The currency belongs to the reader's language: a Latin "EGP" inside an
/// Arabic card is the same defect as an English specialty under a name.
void main() {
  test('an Arabic price reads 1,500 ج.م', () {
    expect(Formatters.egp(150000, arabic: true), '1,500 ج.م');
  });

  test('an English price keeps EGP before the amount', () {
    expect(Formatters.egp(150000), 'EGP 1,500');
  });

  test('the thousands separator is the same in both', () {
    expect(Formatters.egp(50000, arabic: true), '500 ج.م');
    expect(Formatters.egp(1234500, arabic: true), '12,345 ج.م');
  });
}
