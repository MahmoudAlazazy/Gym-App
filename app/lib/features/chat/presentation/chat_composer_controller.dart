import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/services/voice_recorder.dart';

/// What the composer is doing: a message going out, a note being recorded and
/// how long it has run, and when the thread was last read.
///
/// It was eleven setState calls on the screen. The screen listens now and keeps
/// the snackbars and the cubit calls, which need its own context.
class ChatComposerController extends ChangeNotifier {
  ChatComposerController({required this.recorder});

  /// The microphone, opened on the first recording rather than with the screen,
  /// so reading a thread never asks for it.
  final VoiceRecorder recorder;

  final TextEditingController text = TextEditingController();

  /// The longest note this composer records. A chat note is a sentence, not a
  /// call: at three minutes it stops itself and sends what it has.
  static const int maxVoiceSeconds = 180;

  bool sending = false;
  bool recording = false;
  int recordedSeconds = 0;
  DateTime? loadedAt;

  Timer? _tick;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _tick?.cancel();
    recorder.dispose();
    text.dispose();
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  /// Marks the moment the thread was last read, after a load or a send.
  void markLoaded() => _change(() => loadedAt = DateTime.now());

  void setSending(bool value) => _change(() => sending = value);

  /// Starts a note. False means the microphone refused or there is no recorder:
  /// the page says so out loud instead of running a timer that counts nothing.
  ///
  /// [onCap] is called when the note reaches [maxVoiceSeconds]: the composer's
  /// own rule, enforced here rather than by the phone, so the note is sent as it
  /// stands instead of being lost.
  Future<bool> startRecording(void Function() onCap) async {
    if (recording || sending) return true;
    bool started;
    try {
      started = await recorder.start();
    } catch (_) {
      started = false;
    }
    if (_disposed) return false;
    if (!started) return false;
    _change(() {
      recording = true;
      recordedSeconds = 0;
    });
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed) return;
      _change(() => recordedSeconds += 1);
      if (recordedSeconds >= maxVoiceSeconds) onCap();
    });
    return true;
  }

  Future<void> cancelRecording() async {
    _tick?.cancel();
    await recorder.cancel();
    if (_disposed) return;
    _change(() {
      recording = false;
      recordedSeconds = 0;
    });
  }

  /// Stops the recorder and hands back what it wrote, with the length it ran.
  /// Null bytes mean the phone could not write the file.
  Future<({Uint8List? bytes, int seconds})> takeRecording() async {
    _tick?.cancel();
    final seconds = recordedSeconds;
    if (!_disposed) _change(() => recording = false);
    Uint8List? bytes;
    try {
      bytes = await recorder.stop();
    } catch (_) {
      bytes = null;
    }
    if (!_disposed) _change(() => recordedSeconds = 0);
    return (bytes: bytes, seconds: seconds);
  }
}
