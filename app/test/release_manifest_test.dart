// What the release build is allowed to do.
//
// Flutter declares android.permission.INTERNET in the debug and profile
// manifests only. A release APK merged from src/main therefore had no network at
// all, every request failed at the socket, and the first screen told the person
// the server was taking a while. This test reads the manifest the release build
// actually merges and fails if a permission the app cannot work without is
// missing, so the next one is caught here instead of on a phone.
//
// It reads the file rather than running a build on purpose: it costs
// milliseconds, it runs on every `flutter test`, and it needs no Android SDK.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _manifest(String path) {
  final file = File(path);
  expect(file.existsSync(), isTrue, reason: '$path is missing');
  return file.readAsStringSync();
}

void main() {
  const mainManifest = 'android/app/src/main/AndroidManifest.xml';

  test('the release manifest declares the permissions the app needs', () {
    final manifest = _manifest(mainManifest);
    const required = <String>[
      // Every call to the API is an HTTPS request.
      'android.permission.INTERNET',
      // Android 13 and later refuse a notification until he says yes.
      'android.permission.POST_NOTIFICATIONS',
      // The water reminders are alarms the phone holds itself.
      'android.permission.RECEIVE_BOOT_COMPLETED',
    ];
    for (final permission in required) {
      expect(manifest, contains(permission),
          reason: '$permission must be in src/main, not only in the debug '
              'manifest: a release build merges src/main and would lose it');
    }
  });

  test('release builds do not allow cleartext traffic', () {
    final manifest = _manifest(mainManifest);
    expect(manifest, contains('android:usesCleartextTraffic="false"'),
        reason: 'the API is HTTPS only; a release build must not fall back');
  });

  test('the release build is minified and resource-shrunk', () {
    final gradle = File('android/app/build.gradle').readAsStringSync();
    expect(gradle, contains('minifyEnabled true'));
    expect(gradle, contains('shrinkResources true'));
    expect(gradle, contains("'proguard-rules.pro'"));
  });
}
