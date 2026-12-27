import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/push/push_registrar.dart';
import 'package:gym_app/core/session/session_holder.dart';

/// The token is the one thing the server needs to reach this phone, so these
/// pin when it is sent, whose it is, and when it is taken back.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<({String userId, String token, String platform})> saved;
  late List<String> forgotten;
  late String? token;
  late StreamController<String> refresh;
  late int backgroundRegistered;

  PushRegistrar registrar() => PushRegistrar(
        saveToken: ({required userId, required token, required platform}) async {
          saved.add((userId: userId, token: token, platform: platform));
        },
        forgetToken: (value) async => forgotten.add(value),
        readToken: () async => token,
        tokenRefresh: refresh.stream,
        startFirebase: () async {},
        registerBackgroundHandler: () async => backgroundRegistered++,
      );

  setUp(() {
    saved = [];
    forgotten = [];
    refresh = StreamController<String>.broadcast();
    backgroundRegistered = 0;
    token = 'tok-1';
    SessionHolder.instance.signedOut();
  });

  tearDown(() {
    SessionHolder.onSignedIn = null;
    SessionHolder.instance.signedOut();
  });

  test('a signed-in phone sends its token', () async {
    SessionHolder.instance.signedIn('u1');
    await registrar().register();

    expect(saved, hasLength(1));
    expect(saved.single.userId, 'u1');
    expect(saved.single.token, 'tok-1');
    expect(saved.single.platform, isIn(['android', 'ios', 'web']));
  });

  test('nobody signed in means no token is sent', () async {
    await registrar().register();
    expect(saved, isEmpty);
  });

  test('a rotated token is sent straight away', () async {
    SessionHolder.instance.signedIn('u1');
    final r = registrar();
    await r.start();
    saved.clear();

    refresh.add('tok-2');
    await Future<void>.delayed(Duration.zero);

    expect(saved.single.token, 'tok-2');
    r.dispose();
  });

  test('signing in registers without asking the screen', () async {
    final r = registrar();
    await r.start();
    saved.clear();

    SessionHolder.instance.signedIn('u2');
    await Future<void>.delayed(Duration.zero);

    expect(saved.single.userId, 'u2');
    r.dispose();
  });

  test('signing out takes the token back', () async {
    SessionHolder.instance.signedIn('u1');
    final r = registrar();
    await r.register();

    await r.signedOut();
    expect(forgotten, ['tok-1']);
  });

  test('the background handler is registered when Firebase starts', () async {
    final r = registrar();
    await r.start();

    expect(backgroundRegistered, 1);
    r.dispose();
  });

  test('no token from the platform is not an error', () async {
    SessionHolder.instance.signedIn('u1');
    token = null;
    await registrar().register();
    expect(saved, isEmpty);
  });
}
