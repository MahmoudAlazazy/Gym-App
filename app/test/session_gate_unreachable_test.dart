import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/session/session_gate.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';

/// A request that timed out says nothing about the database and nothing about
/// the session. It used to be reported as a missing schema file, which sent him
/// looking for a SQL file that was not missing.
class _Repo implements AuthRepository {
  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {}

  _Repo(this.answer);

  final Object? answer;

  @override
  Future<AppUser?> currentUser() async {
    final value = answer;
    if (value is Exception) throw value;
    return value as AppUser?;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A server that answers long after the splash has given up on it.
class _SlowRepo implements AuthRepository {
  @override
  Future<AppUser?> currentUser() =>
      Future<AppUser?>.delayed(const Duration(seconds: 5), () => null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<SessionDecision> _decide(Object? answer) =>
    SessionGate(loadCurrentUser: LoadCurrentUser(_Repo(answer))).decide();

void main() {
  test('a timeout is unreachable, not a missing schema file', () async {
    final decision =
        await _decide(const AppException('slow', code: 'timeout'));
    expect(decision.destination, SessionDestination.unreachable);
  });

  test('a dropped connection is unreachable', () async {
    final decision =
        await _decide(const AppException('down', code: 'network'));
    expect(decision.destination, SessionDestination.unreachable);
  });

  test('a server error is unexpected, never a missing schema file', () async {
    final decision =
        await _decide(const AppException('boom', code: 'http_500'));
    expect(decision.destination, SessionDestination.unexpected);
    expect(decision.missingFile, isNull);
  });

  test('an exception the gate does not know is unexpected too', () async {
    final decision = await _decide(const FormatException('not json'));
    expect(decision.destination, SessionDestination.unexpected);
  });

  test('a read that outlives the boot budget is unreachable, not a stall', () async {
    final gate = SessionGate(
      loadCurrentUser: LoadCurrentUser(_SlowRepo()),
      bootBudget: const Duration(milliseconds: 20),
    );
    final decision = await gate.decide();
    expect(decision.destination, SessionDestination.unreachable);
  });

  test('nobody signed in still opens the walkthrough', () async {
    expect((await _decide(null)).destination, SessionDestination.onboarding);
  });
}
