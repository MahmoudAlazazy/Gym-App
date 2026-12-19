/// Shrinks a clip before it is uploaded.
///
/// A phone records ten to thirty megabytes for a clip that reads the same at
/// 720p, and the upload is the slow half of sending it. The web build has no
/// recorder to compress, so the stub answers null there and the caller keeps the
/// original file.
export 'video_compressor_stub.dart'
    if (dart.library.io) 'video_compressor_io.dart';
