import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/constants/coach_defaults.dart';

void main() {
  test('a coach with no photo gets the bundled artwork, never a URL', () {
    expect(CoachDefaults.photoOrDefault(null), isA<AssetImage>());
    expect(CoachDefaults.photoOrDefault('   '), isA<AssetImage>());
    final bundled = CoachDefaults.photoOrDefault(null) as AssetImage;
    expect(bundled.assetName, 'assets/images/coach_hero_clean.jpg');
    // The same file the app ships, so the default cannot drift from the asset.
    expect(CoachDefaults.assetPath, bundled.assetName);
  });

  test("a coach's own photo still comes from the API", () {
    final provider = CoachDefaults.photoOrDefault('https://example.test/a.jpg');
    expect(provider, isA<NetworkImage>());
    expect((provider as NetworkImage).url, 'https://example.test/a.jpg');
  });

  test('the default is the case a wide frame crops, an own photo is not', () {
    expect(CoachDefaults.isDefault(null), isTrue);
    expect(CoachDefaults.isDefault(''), isTrue);
    expect(CoachDefaults.isDefault('https://example.test/a.jpg'), isFalse);
  });
}
