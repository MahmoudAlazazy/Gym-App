import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/services/document_picker.dart';

/// The clip playing in the frame, and the line under it when something went
/// wrong.
///
/// It was a message, a flag and a video controller on the screen, with twelve
/// setState calls around them. The screen listens now.
class FormCheckPreviewController extends ChangeNotifier {
  /// A message for the client, in his own language, for a failure the database
  /// or the phone produced.
  String? message;
  bool messageIsError = false;

  /// The clip he chose, playing in his frame in place of the still. Null until
  /// he records or picks one, and null again if the file cannot be played.
  VideoPlayerController? video;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    video?.dispose();
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  /// Clears whatever the last attempt said.
  void clear() => _change(() {
        message = null;
        messageIsError = false;
      });

  void say(String? text, {required bool isError}) => _change(() {
        message = text;
        messageIsError = isError;
      });

  /// Puts the clip he chose into the frame and starts it, so he sees the set he
  /// is about to send rather than a stock photo of somebody else lifting.
  ///
  /// [failedText] is the sentence for a clip the phone cannot show, in the
  /// page's language, so this stays out of the language table.
  Future<void> playClip(PickedDocument clip, String failedText) async {
    final previous = video;
    _change(() => video = null);
    await previous?.dispose();
    VideoPlayerController next;
    try {
      // The picker hands back bytes, and the player reads a file: the clip is
      // written once to the cache so it can be seen before it is sent.
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/formcheck-preview.${clip.extension}');
      await file.writeAsBytes(clip.bytes, flush: true);
      next = VideoPlayerController.file(file);
    } catch (_) {
      if (_disposed) return;
      say(failedText, isError: true);
      return;
    }
    try {
      await next.initialize();
      await next.setLooping(true);
      await next.play();
      if (_disposed) {
        await next.dispose();
        return;
      }
      _change(() => video = next);
    } catch (_) {
      // A clip the phone cannot decode leaves the still in place; the send still
      // carries the file itself, so nothing is lost.
      await next.dispose();
      if (_disposed) return;
      say(failedText, isError: true);
    }
  }

  void togglePlayback() {
    final playing = video;
    if (playing == null || !playing.value.isInitialized) return;
    _change(() {
      playing.value.isPlaying ? playing.pause() : playing.play();
    });
  }
}
