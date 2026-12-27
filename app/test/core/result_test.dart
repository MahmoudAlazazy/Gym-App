// One failure contract.
//
// The workouts feature answered with Result<T> carrying an AppException while
// the rest of the app answered with Either<AppFailure, T>. A caller that needed
// to know "was this a network failure?" had to read the code string in one
// place and the kind in the other. Result now carries the same AppFailure.
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/error/app_failure.dart';
import 'package:gym_app/core/result/result.dart';

void main() {
  test('a guard keeps the kind of the exception it caught', () async {
    final result = await Result.guard<int>(() async {
      throw const AppException('no connection', code: 'network');
    });
    expect(result.isFailure, isTrue);
    final failure = result.failureOrNull!;
    expect(failure.kind, FailureKind.network);
    expect(failure.isRetryable, isTrue);
    expect(failure.message, 'no connection');
  });

  test('a guard turns anything else into a failure, not an exception', () async {
    final result = await Result.guard<int>(() async {
      throw StateError('bad shape');
    });
    expect(result.isFailure, isTrue);
    expect(result.failureOrNull!.kind, FailureKind.unknown);
  });

  test('a success carries the value and no failure', () async {
    final result = await Result.guard<int>(() async => 7);
    expect(result.isSuccess, isTrue);
    expect(result.valueOrNull, 7);
    expect(result.failureOrNull, isNull);
  });

  test('fold sees an AppFailure, the same type the rest of the app uses',
      () async {
    final result = await Result.guard<int>(() async {
      throw const AppException('too many', code: 'too_many_requests');
    });
    final kind = result.fold<int>((_) => -1, (failure) => failure.kind.index);
    expect(kind, FailureKind.tooManyRequests.index);
  });
}
