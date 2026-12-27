import 'dart:typed_data';

import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:fit_club_coach/core/ui/widgets/network_photo.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_cache_manager/src/result/file_info.dart';
import 'package:flutter_cache_manager/src/result/file_response.dart';

/// A cache manager that answers from memory instead of the phone's disk.
///
/// The plugin's own manager opens a database and asks `path_provider` for a
/// directory, and a widget test has neither: every picture failed before the
/// widget could draw its fallback. This one keeps a single PNG in the system's
/// temp directory - no plugin, no database - and fails every other URL, which is
/// exactly what a screen's "picture did not load" path needs to be tested.
class FakeImageCache implements BaseCacheManager {
  FakeImageCache({this.failing = false, Uint8List? picture})
      : _picture = picture;

  /// True when every picture should fail, for the fallback tests.
  final bool failing;

  /// A real picture to answer with, so a capture can show a loaded photo
  /// instead of the fallback a blank 1x1 leaves.
  final Uint8List? _picture;
  File? _file;

  /// A 1x1 transparent PNG.
  static final Uint8List _png = Uint8List.fromList(const <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);

  File _stored() {
    final existing = _file;
    if (existing != null) return existing;
    const fs = LocalFileSystem();
    final file = fs.file('${fs.systemTempDirectory.path}/fake-image-cache.png')
      ..writeAsBytesSync(_picture ?? _png);
    _file = file;
    return file;
  }

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) {
    if (failing) {
      return Stream<FileResponse>.error(StateError('no picture at $url'));
    }
    return Stream<FileResponse>.value(
      FileInfo(_stored(), FileSource.Cache,
          DateTime.now().add(const Duration(hours: 1)), url),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Wraps [child] so every picture inside it goes through a [FakeImageCache].
///
/// The cache reaches the pictures through the tree, not through a static, so a
/// test scopes exactly the widgets it pumps.
Widget withFakeImageCache(Widget child, {bool failing = false}) =>
    ImageCacheScope(
      cacheManager: FakeImageCache(failing: failing),
      child: child,
    );
