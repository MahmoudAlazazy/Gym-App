import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/error/repository_guard.dart';

/// Every repository used to carry its own copy of this wrapper. These pin the
/// contract the copies were supposed to share.
void main() {
  test('a value comes straight through', () async {
    expect(await guardRepository(() async => 7), 7);
  });

  test('an AppException keeps its code', () async {
    await expectLater(
      guardRepository<int>(
          () async => throw const AppException('gone', code: 'auth')),
      throwsA(isA<AppException>().having((e) => e.code, 'code', 'auth')),
    );
  });

  test('anything else becomes an unknown AppException', () async {
    await expectLater(
      guardRepository<int>(() async => throw StateError('boom')),
      throwsA(isA<AppException>().having((e) => e.code, 'code', 'unknown')),
    );
  });
}
