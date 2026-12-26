import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import 'document_picker.dart';
import 'video_compressor.dart';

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

  /// The camera, at the low setting the camera app offers: a form check does
  /// not need a cinema file, and a small clip uploads in seconds. If the phone
  /// will not answer on the channel, the ordinary picker still opens.
  Future<PickedClip?> record() async {
    final path = await _lowQualityRecording();
    if (path != null) return _read(path);
    return _pick(ImageSource.camera);
  }

  static const MethodChannel _camera =
      MethodChannel('fitclub/camera');

  /// The phone's own camera, recorded small. Null means this phone did not
  /// answer, and the caller falls back.
  Future<String?> _lowQualityRecording() async {
    try {
      final recorded =
          await _camera.invokeMethod<String>('recordLowQuality');
      if (recorded == null || recorded.isEmpty) return null;
      return recorded;
    } on PlatformException catch (e) {
      if (e.code == 'camera_failed' || e.code == 'no_camera') return null;
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// A clip at [path], measured and read the same way the picker's own file is.
  Future<PickedClip> _read(String path) async {
    final file = File(Uri.parse(path).toFilePath());
    final name = file.path.split('/').last;
    final extension =
        name.contains('.') ? name.split('.').last.toLowerCase() : 'mp4';
    final bytes = await _shrink(file.path);
    if (bytes.length > DocumentPicker.maxVideoBytes) {
      throw const AppPickerException(VideoPicker.tooBig);
    }
    return PickedClip(
      PickedDocument(name: name, extension: extension, bytes: bytes),
      durationSeconds: await _duration(file.path),
    );
  }

  /// The clip at 720p, which is what a form check needs: the same set reads the
  /// same, and a phone's ordinary recording lands under the cap instead of
  /// being refused for a size the compressor could have removed. A file the
  /// compressor cannot touch is uploaded as it is.
  Future<Uint8List> _shrink(String path) async {
    final shrunk = await VideoCompressor.shrinkTo720(path);
    if (shrunk != null) return shrunk;
    return File(path).readAsBytes();
  }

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
    // Shrunk before it is measured: a clip refused for being 30 MB is a clip
    // the compressor would have taken to 4.
    final bytes = await _shrink(file.path);
    if (bytes.length > DocumentPicker.maxVideoBytes) {
      throw const AppPickerException(VideoPicker.tooBig);
    }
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
