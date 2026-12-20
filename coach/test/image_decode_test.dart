import 'dart:io';

import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/programs/presentation/widgets/catalogue_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every picture is decoded at the size it is drawn.
///
/// The image cache holds whole bitmaps: a 3000x4000 phone photo decoded for a
/// 40px tile is about 48 MB of pixels, and a screen of them evicts every other
/// picture and stutters. `UserAvatar` and the chat thread already did this; the
/// other call sites decoded the size the picture was uploaded at. These two
/// checks hold the rule: one tile drawn for real, and a guard over every image
/// in `lib/` so a new one cannot quietly skip it.

void main() {
  testWidgets('a thumbnail asks for its drawn size, not the upload size',
      (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: const Scaffold(
        body: Center(child: CatalogueThumb(path: '/media/exercise.jpg', size: 40)),
      ),
    ));

    final image = tester.widget<Image>(find.byType(Image));
    final provider = image.image;
    expect(provider, isA<ResizeImage>(),
        reason: 'a picture that is not resized decodes at its own resolution');
    expect((provider as ResizeImage).width, (40 * 2.0).round());
  });

  test('no image in the app is decoded at its own resolution', () {
    final missing = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final source = entity.readAsStringSync();
      for (final call in _imageCalls(source)) {
        final wantsCache = call.startsWith('CachedNetworkImage');
        final key = wantsCache ? 'memCacheWidth' : 'cacheWidth';
        if (!call.contains(key)) {
          final line = source.substring(0, source.indexOf(call)).split('\n').length;
          missing.add('${entity.path}:$line');
        }
      }
    }

    expect(missing, isEmpty,
        reason: 'these images are decoded at full size: ${missing.join(', ')}');
  });
}

/// Every `Image.network(` / `Image.memory(` / `CachedNetworkImage(` call with
/// its own argument list, so a `cacheWidth` in the next widget does not count.
Iterable<String> _imageCalls(String source) sync* {
  for (final name in const [
    'Image.network(',
    'Image.memory(',
    'CachedNetworkImage(',
  ]) {
    var from = source.indexOf(name);
    while (from != -1) {
      final start = from + name.length;
      var depth = 1;
      var i = start;
      while (i < source.length && depth > 0) {
        final c = source[i];
        if (c == '(') depth++;
        if (c == ')') depth--;
        i++;
      }
      yield source.substring(from, i);
      from = source.indexOf(name, i);
    }
  }
}
