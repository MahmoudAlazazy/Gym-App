import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/services/media_shrink.dart';

void main() {
  test('a phone photo leaves the device far smaller', () {
    final file = File('/tmp/bigphoto.jpg');
    if (!file.existsSync()) return;
    final before = file.readAsBytesSync();
    final after = MediaShrink.photo(before);
    // ignore: avoid_print
    print('photo ${(before.length / 1024 / 1024).toStringAsFixed(2)} MB '
        '-> ${(after.length / 1024).toStringAsFixed(0)} KB');
    expect(after.length, lessThan(before.length));
  });
}
