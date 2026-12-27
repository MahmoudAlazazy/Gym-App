import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../../../core/observability/app_log.dart';

/// Fetches a clip to a file on the phone so it can be decoded.
///
/// The clip already exists in the app's storage and is already served over the
/// app's own authorized upload URL; this only brings it to a local path, because
/// a decoder reads files and the pose model must not wait on a socket for every
/// frame.
abstract class VideoDownloader {
  /// Returns the local path of the clip. [onProgress] is called with 0 to 1
  /// while it arrives, or with a negative value when the server does not say how
  /// large the file is.
  Future<String> fetch(
    String url, {
    required String intoFileName,
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
  });

  /// Removes a file this downloader wrote. Called even when the analysis failed:
  /// a private clip is not left lying in a temporary folder.
  Future<void> discard(String path);
}

class DeviceVideoDownloader implements VideoDownloader {
  DeviceVideoDownloader({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<String> fetch(
    String url, {
    required String intoFileName,
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final directory = await getTemporaryDirectory();
    final folder = Directory('${directory.path}/fitclub_analysis');
    if (!await folder.exists()) await folder.create(recursive: true);
    final safeName = intoFileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final file = File('${folder.path}/$safeName');

    final request = http.Request('GET', Uri.parse(url));
    final response = await _client.send(request);
    if (response.statusCode != 200) {
      throw HttpException('The clip could not be downloaded (${response.statusCode}).', uri: Uri.parse(url));
    }
    final total = response.contentLength;
    final sink = file.openWrite();
    var received = 0;
    try {
      await for (final chunk in response.stream) {
        if (isCancelled?.call() ?? false) {
          throw const _Cancelled();
        }
        sink.add(chunk);
        received += chunk.length;
        if (total != null && total > 0) {
          onProgress?.call((received / total).clamp(0.0, 1.0));
        } else {
          onProgress?.call(-1);
        }
      }
    } catch (error, stack) {
      AppLog.warn('video_downloader', error, stack);
      await sink.flush();
      await sink.close();
      if (await file.exists()) await file.delete();
      rethrow;
    }
    await sink.flush();
    await sink.close();
    return file.path;
  }

  @override
  Future<void> discard(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}

class _Cancelled implements Exception {
  const _Cancelled();
}
