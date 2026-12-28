import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// The clip as the decoder needs it: a file on disk.
///
/// A picked clip arrives as bytes, and the frame decoder reads a path. This
/// writes the bytes into the app's own cache for the length of one analysis and
/// deletes the file however the run ends: a form-check clip is the client's, and
/// a copy of it should not outlive the reading of it.
class ClipFile {
  const ClipFile();

  Future<String> write(Uint8List bytes, {required String extension}) async {
    final directory = await getTemporaryDirectory();
    final folder = Directory('${directory.path}/form_check');
    if (!await folder.exists()) await folder.create(recursive: true);
    final file = File(
      '${folder.path}/${DateTime.now().microsecondsSinceEpoch}.$extension',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<void> discard(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}
