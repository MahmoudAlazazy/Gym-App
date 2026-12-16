import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Making what leaves the phone small before it leaves.
///
/// A phone camera writes five megabytes for one plate, and a gym clip is tens
/// of megabytes: over a mobile connection that is minutes, which is the wait he
/// refused. A meal photo only has to be clear enough for a coach to see what is
/// on the plate, and a form-check clip only has to be clear enough to judge a
/// lift, so both are made smaller on the device first.
abstract final class MediaShrink {
  /// Long edge of a shrunk meal photo. A coach looks at it on a phone, and the
  /// app draws it in a card: 1280 is more than either needs.
  static const int photoMaxSide = 1280;

  /// JPEG quality for the shrunk photo. 82 keeps the food readable without the
  /// size a quality of 95 costs.
  static const int photoQuality = 82;

  /// A photo resized so its long edge is at most [maxSide] and re-encoded as
  /// JPEG. Anything that cannot be decoded is returned untouched: sending the
  /// original is better than sending nothing.
  static Uint8List photo(Uint8List bytes,
      {int maxSide = photoMaxSide, int quality = photoQuality}) {
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return bytes;
      final long = decoded.width > decoded.height ? decoded.width : decoded.height;
      final resized = long <= maxSide
          ? decoded
          : img.copyResize(
              decoded,
              width: decoded.width >= decoded.height ? maxSide : null,
              height: decoded.height > decoded.width ? maxSide : null,
              interpolation: img.Interpolation.average,
            );
      final encoded = img.encodeJpg(resized, quality: quality);
      // A re-encode that came out bigger than the original is not a win.
      return encoded.length < bytes.length
          ? Uint8List.fromList(encoded)
          : bytes;
    } catch (_) {
      return bytes;
    }
  }
}
