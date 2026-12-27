import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../session/session_holder.dart';

/// Keeps this phone's push token on the server for whoever is signed in.
///
/// The server already writes the notification row and sends the push (see
/// backend notify.ts); what was missing was a token to send it to. Firebase
/// hands one out per install, it changes on its own schedule, and it belongs to
/// the person signed in - so it is registered on sign-in, re-registered when
/// the app comes back to the foreground and when Firebase rotates it, and
/// removed on sign-out so a shared phone stops receiving the last person's
/// decisions.
///
/// Permission is not asked here: the app already asks for notification
/// permission when it sets up its local reminders, and asking twice would be
/// two prompts for one thing.
/// What Firebase runs for a message that arrives while the app is not in
/// front.
///
/// Nothing is drawn here: a message with a notification block is shown by the
/// system itself, and the row behind it is already in the in-app list. It has
/// to exist all the same, or a message that carries only data is dropped and
/// the person is never told anything happened.
@pragma('vm:entry-point')
Future<void> pushBackgroundHandler(RemoteMessage message) async {
  debugPrint('[push] background message ${message.messageId ?? ''}');
}

class PushRegistrar with WidgetsBindingObserver {
  PushRegistrar({
    required Future<void> Function({
      required String userId,
      required String token,
      required String platform,
    }) saveToken,
    required Future<void> Function(String token) forgetToken,
    Future<String?> Function()? readToken,
    Stream<String>? tokenRefresh,
    Future<void> Function()? startFirebase,
    Future<void> Function()? registerBackgroundHandler,
  })  : _saveToken = saveToken,
        _forgetToken = forgetToken,
        _readToken = readToken ??
            (() => FirebaseMessaging.instance.getToken()),
        _tokenRefresh =
            tokenRefresh ?? FirebaseMessaging.instance.onTokenRefresh,
        _startFirebase = startFirebase ??
            (() async {
              if (Firebase.apps.isEmpty) await Firebase.initializeApp();
            }),
        _registerBackgroundHandler = registerBackgroundHandler ??
            (() async {
              FirebaseMessaging.onBackgroundMessage(pushBackgroundHandler);
            });

  final Future<void> Function({
    required String userId,
    required String token,
    required String platform,
  }) _saveToken;
  final Future<void> Function(String token) _forgetToken;
  final Future<String?> Function() _readToken;
  final Stream<String> _tokenRefresh;
  final Future<void> Function() _startFirebase;
  final Future<void> Function() _registerBackgroundHandler;

  StreamSubscription<String>? _refresh;
  String? _lastToken;
  bool _started = false;

  /// Starts Firebase and registers what this phone already has.
  ///
  /// A platform with no Firebase configuration, a phone with no Google Play
  /// services, or a refused permission all leave push switched off; none of
  /// them may stop the app from starting.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      // A phone with no Play services, a project with no key, or a plugin that
      // never answers: none of them may hold the app. The timeout is the guard
      // for the last one.
      await _startFirebase().timeout(const Duration(seconds: 8));
      // Without this the app is only reachable while it is in front: a message
      // that carries no notification block is handed to the background
      // handler, and with none registered Android drops it.
      await _registerBackgroundHandler();
    } catch (error) {
      debugPrint('[push] firebase did not start: $error');
      return;
    }
    try {
      _refresh = _tokenRefresh.listen((token) {
        _lastToken = token;
        unawaited(_register(token));
      });
      WidgetsBinding.instance.addObserver(this);
      SessionHolder.onSignedIn = () => unawaited(register());
      await register();
    } catch (error) {
      // Registration is not worth a broken start: the notification still lands
      // in the in-app list.
      debugPrint('[push] registration stopped: $error');
    }
  }

  /// Reads the current token and sends it to the server, if someone is signed
  /// in. Called on start, on sign-in and whenever the app returns to the front.
  Future<void> register() async {
    final userId = SessionHolder.instance.userId;
    if (userId == null) return;
    try {
      final token = await _readToken().timeout(const Duration(seconds: 8));
      if (token == null || token.isEmpty) return;
      _lastToken = token;
      await _register(token);
    } catch (error) {
      // No Play services, no APNs entitlement, no network: the notification
      // still lands in the in-app list, which is the record that matters.
      debugPrint('[push] no token: $error');
    }
  }

  Future<void> _register(String token) async {
    final userId = SessionHolder.instance.userId;
    if (userId == null) return;
    try {
      await _saveToken(userId: userId, token: token, platform: _platform)
          .timeout(const Duration(seconds: 10));
    } catch (error) {
      debugPrint('[push] token not stored: $error');
    }
  }

  /// Drops this phone's token when the person signs out.
  Future<void> signedOut() async {
    final token = _lastToken;
    _lastToken = null;
    if (token == null) return;
    try {
      await _forgetToken(token).timeout(const Duration(seconds: 10));
    } catch (error) {
      debugPrint('[push] token not removed: $error');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A token that changed while the app was in the background is only known
    // now, and a reinstall hands out a new one.
    if (state == AppLifecycleState.resumed) unawaited(register());
  }

  void dispose() {
    _refresh?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }

  static String get _platform {
    if (kIsWeb) return 'web';
    return Platform.isIOS ? 'ios' : 'android';
  }
}
