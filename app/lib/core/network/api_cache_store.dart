import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Where the read cache lives between launches.
///
/// The cache in [ApiCache] is memory-only, so a cold start with no network had
/// nothing to show: every screen went straight to its error state even though
/// the same data had been read an hour earlier. This writes the entries to
/// preferences under one key and reads them back at startup.
///
/// Keys already carry the account they were read for (`userId|path`), so a
/// second account on the same phone cannot be answered from the first one's
/// rows on disk either.
class ApiCacheStore {
  ApiCacheStore({Future<SharedPreferences> Function()? preferences})
      : _preferences = preferences ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _preferences;

  static const String key = 'fitclub.api_cache_v1';

  /// Reads what was stored, as `{cacheKey: {data, at}}`. Anything unreadable is
  /// dropped rather than thrown: a cache that cannot be parsed is a cache with
  /// nothing in it, not a broken launch.
  Future<Map<String, ({Object? data, DateTime storedAt})>> load() async {
    final prefs = await _preferences();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      final out = <String, ({Object? data, DateTime storedAt})>{};
      decoded.forEach((k, v) {
        if (k is! String || v is! Map) return;
        final at = DateTime.tryParse('${v['at']}');
        if (at == null) return;
        out[k] = (data: v['data'], storedAt: at);
      });
      return out;
    } catch (_) {
      return const {};
    }
  }

  Future<void> save(Map<String, ({Object? data, DateTime storedAt})> entries) async {
    final prefs = await _preferences();
    if (entries.isEmpty) {
      await prefs.remove(key);
      return;
    }
    final encoded = <String, dynamic>{
      for (final entry in entries.entries)
        entry.key: {
          'at': entry.value.storedAt.toIso8601String(),
          'data': entry.value.data,
        },
    };
    await prefs.setString(key, jsonEncode(encoded));
  }

  Future<void> clear() async {
    final prefs = await _preferences();
    await prefs.remove(key);
  }
}
