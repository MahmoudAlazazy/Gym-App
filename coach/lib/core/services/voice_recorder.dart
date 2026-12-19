import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Records one voice note from the phone's microphone.
///
/// The clip is written to a temporary file and handed back as bytes, so the
/// caller uploads exactly what was recorded. Recording needs a real device:
/// [start] answers false where there is no microphone to open, and the screen
/// says so instead of showing a timer that records nothing.
class VoiceRecorder {
  /// The plugin is opened on the first recording, not when the screen is built:
  /// a screen that only reads a thread never touches the microphone, and a test
  /// with no microphone plugin can still build the thread.
  AudioRecorder? _recorderInstance;
  AudioRecorder get _recorder => _recorderInstance ??= AudioRecorder();

  Future<bool> start() async {
    if (kIsWeb) return false;
    if (!await _recorder.hasPermission()) return false;
    final directory = await getTemporaryDirectory();
    final path = '${directory.path}/note-${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 96000, sampleRate: 44100),
      path: path,
    );
    return true;
  }

  /// Stops and returns what was recorded, or null when nothing was written.
  Future<Uint8List?> stop() async {
    final path = await _recorder.stop();
    if (path == null) return null;
    final file = File(path);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    await file.delete().catchError((Object _) => file);
    return bytes.isEmpty ? null : bytes;
  }

  Future<void> cancel() async {
    await _recorder.cancel();
  }

  Future<void> dispose() async {
    await _recorderInstance?.dispose();
    _recorderInstance = null;
  }
}
