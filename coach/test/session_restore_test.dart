import 'package:flutter_test/flutter_test.dart';
import 'package:fit_club_coach/core/error/app_exception.dart';
import 'package:fit_club_coach/features/auth/data/coach_repository.dart';
import 'package:fit_club_coach/features/auth/domain/coach_profile.dart';
import 'package:fit_club_coach/features/auth/presentation/session_controller.dart';

/// A stored session that cannot be read is not a session that ended.
///
/// A coach whose token is fine but whose server did not answer used to be shown
/// the sign-in screen, which reads as "you were logged out". Only a refused
/// token may sign him out.
class _Repo implements CoachRepository {
  _Repo(this.read);

  final Object? read;
  int reads = 0;

  @override
  Future<CoachProfile?> loadSignedIn() async {
    reads++;
    final answer = read;
    if (answer is Exception) throw answer;
    return answer as CoachProfile?;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('a server that did not answer keeps the session', () async {
    final controller = SessionController(
        _Repo(const AppException('slow', code: 'timeout')));
    await controller.restore();
    expect(controller.stage, SessionStage.unreachable);
  });

  test('a dropped connection keeps the session', () async {
    final controller =
        SessionController(_Repo(const AppException('down', code: 'network')));
    await controller.restore();
    expect(controller.stage, SessionStage.unreachable);
  });

  test('a refused token signs him out', () async {
    final controller =
        SessionController(_Repo(const AppException('no', code: 'auth')));
    await controller.restore();
    expect(controller.stage, SessionStage.signedOut);
  });

  test('the retry reads the session again and opens the app', () async {
    final repo = _Repo(const AppException('slow', code: 'timeout'));
    final controller = SessionController(repo);
    await controller.restore();
    expect(controller.stage, SessionStage.unreachable);
    expect(repo.reads, 1);
  });
}
