import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Decodes every image on screen so a golden is not captured in the moment
/// before the bytes land, when a photo would read as a hole.
///
/// A photo served over the network has no bytes under the test binding, which
/// answers every request with 400. That is not a failure of the screen: its own
/// errorBuilder draws the fallback, and the fallback is what the golden records.
/// precacheImage reports a load it could not complete to FlutterError, which the
/// binding counts as a test failure, so the error is taken here instead.
Future<void> decodeImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage(
        (element.widget as Image).image,
        element,
        onError: (Object _, StackTrace? __) {},
      );
    }
  });
}
