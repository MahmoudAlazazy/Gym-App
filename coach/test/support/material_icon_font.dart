import 'dart:io';

/// The Material icon font that ships with the SDK running this test.
///
/// A widget test draws every icon as an empty box unless the font is loaded by
/// hand. The path is resolved from the running Dart executable, not from a fixed
/// location: this project moved once already and the boxes came back with it.
File? materialIconFont() {
  const tail = 'artifacts/material_fonts/MaterialIcons-Regular.otf';
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 6; i++) {
    final candidate = File('${dir.path}/$tail');
    if (candidate.existsSync()) return candidate;
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  final home = Platform.environment['HOME'];
  if (home != null) {
    final candidate = File('$home/sdk/flutter/bin/cache/$tail');
    if (candidate.existsSync()) return candidate;
  }
  return null;
}
