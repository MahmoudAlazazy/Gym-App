import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import 'document_picker.dart';

/// A clip the client chose, with the length read from the file itself when the
/// platform could give it.
class PickedClip {
  const PickedClip(this.document, {this.durationSeconds});

  final PickedDocument document;

  /// Null means the length could not be read, not zero.
  final int? durationSeconds;
}

/// Picking a form-check clip: from the camera, or from what is already on the
/// phone.
///
/// The camera is offered first because the whole point is filming a set, but a
/// clip recorded earlier is just as good, so both are always available.
class VideoPicker {
  const VideoPicker();

  /// Thrown when the phone refused the camera, so the screen can name the
  /// setting to change instead of showing a platform error code.
  static const String cameraDenied = 'camera_denied';

  /// The clip is over the size the API will take.
  static const String tooBig = 'clip_too_big';

  Future<PickedClip?> record() => _pick(ImageSource.camera);

  Future<PickedClip?> browse() => _pick(ImageSource.gallery);

  Future<PickedClip?> _pick(ImageSource source) async {
    final XFile? file;
    try {
      file = await ImagePicker()
          .pickVideo(source: source, maxDuration: const Duration(minutes: 3));
    } on PlatformException catch (e) {
      if (e.code == 'camera_access_denied' || e.code == 'photo_access_denied') {
        throw const AppPickerException(VideoPicker.cameraDenied);
      }
      rethrow;
    }
    if (file == null) return null; // cancelled, which is not a failure
    // The length is read from the file itself before it is loaded: a three
    // minute clip read into memory first is how a phone runs out of it.
    final size = await file.length();
    if (size > DocumentPicker.maxVideoBytes) {
      throw const AppPickerException(VideoPicker.tooBig);
    }
    final bytes = await file.readAsBytes();
    final name = file.name.isEmpty ? 'clip.mp4' : file.name;
    final extension =
        name.contains('.') ? name.split('.').last.toLowerCase() : 'mp4';
    return PickedClip(
      PickedDocument(name: name, extension: extension, bytes: bytes),
      durationSeconds: await _duration(file.path),
    );
  }

  /// The clip's own length, in whole seconds, or null when it cannot be read.
  Future<int?> _duration(String path) async {
    final controller = VideoPlayerController.file(File(path));
    try {
      await controller.initialize();
      final d = controller.value.duration;
      return d.inSeconds == 0 ? null : d.inSeconds;
    } catch (_) {
      return null;
    } finally {
      await controller.dispose();
    }
  }
}

/// A picker failure the screen can act on, with a code rather than a platform
/// message.
class AppPickerException implements Exception {
  const AppPickerException(this.code);

  final String code;

  @override
  String toString() => code;
}
