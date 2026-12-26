import 'package:fit_club_coach/core/observability/app_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(AppLog.clear);

  test('a caught failure is kept with where it happened', () {
    AppLog.warn('chat_thread_cubit', StateError('no thread'));

    expect(AppLog.recent, hasLength(1));
    expect(AppLog.recent.single.context, 'chat_thread_cubit');
    expect(AppLog.recent.single.error, isA<StateError>());
  });

  test('the buffer is bounded, so a failing loop cannot grow without a limit', () {
    for (var i = 0; i < 260; i++) {
      AppLog.warn('loop', 'failure $i');
    }

    expect(AppLog.recent, hasLength(200));
    // The newest is kept: the last thing that failed is what a report needs.
    expect(AppLog.recent.last.error, 'failure 259');
  });

  test('a reporter set by the app receives every record', () {
    final seen = <LogRecord>[];
    AppLog.onError = seen.add;
    addTearDown(() => AppLog.onError = null);

    AppLog.warn('save', Exception('refused'), StackTrace.current);

    expect(seen, hasLength(1));
    expect(seen.single.stack, isNotNull);
  });

  test('recent is a snapshot, not the live buffer', () {
    AppLog.warn('one', 'a');
    final snapshot = AppLog.recent;
    AppLog.warn('two', 'b');

    expect(snapshot, hasLength(1));
    expect(AppLog.recent, hasLength(2));
  });
}
