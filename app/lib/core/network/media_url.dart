/// A media path from the API, turned into something the app can fetch.
///
/// Four data sources had their own copy of this, each with the same three rules
/// (trim, keep a full URL, join a path to the API host). Four copies of a rule
/// is four places for it to drift, and a media link that works on one screen and
/// not another.
///
/// Null when there is nothing to show, so a caller writes
/// `ApiConfig.mediaUrl(row['photo'])` and does not re-check the empty case.
library;

import 'api_config.dart';

/// Returns [raw] as a full URL, or null when it is empty or not text.
String? mediaUrl(Object? raw) {
  final path = raw is String ? raw.trim() : '';
  if (path.isEmpty) return null;
  if (path.startsWith('http://') || path.startsWith('https://')) return path;
  final base = ApiConfig.normalizedBaseUrl;
  return path.startsWith('/') ? '$base$path' : '$base/$path';
}
