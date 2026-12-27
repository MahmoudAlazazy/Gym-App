import 'dart:async';

import '../session/session_holder.dart';
import 'api_cache_store.dart';
import 'api_client.dart';

/// A small, honest read cache in front of [ApiClient].
///
/// The app opens a screen and waits for a network round trip today. Most of
/// those reads are the same few paths - the client's programme, the coach's
/// list, the catalogue - and they change rarely. This layer answers the second
/// and later opens from memory, and lets the screen show what it already has
/// while a fresh copy is fetched.
///
/// It is deliberately plain: one map, a time to live per entry, and an
/// invalidation by path prefix when something is written. No background
/// isolate, no database, nothing that has to be migrated later.
class ApiCache {
  ApiCache(
      {this.defaultTtl = const Duration(minutes: 2),
      this.maxEntries = 200,
      this.staleMaxAge = const Duration(hours: 24),
      ApiCacheStore? store})
      : _store = store;

  final Duration defaultTtl;
  final int maxEntries;

  /// How old a stored entry may be and still be shown when the network is not
  /// there. A day: the plan, the programme and the catalogue do not change
  /// hourly, and the alternative on a train is an error screen.
  final Duration staleMaxAge;

  final ApiCacheStore? _store;

  final Map<String, _Entry> _entries = <String, _Entry>{};

  /// Reads what was stored on the previous run. Entries older than
  /// [staleMaxAge] are dropped instead of restored.
  Future<void> restore() async {
    final store = _store;
    if (store == null) return;
    final Map<String, ({Object? data, DateTime storedAt})> stored;
    try {
      stored = await store.load();
    } catch (_) {
      // No preferences on this platform, or unreadable ones. The cache simply
      // starts empty, exactly as it did before it could persist.
      return;
    }
    final now = DateTime.now();
    stored.forEach((key, value) {
      if (now.difference(value.storedAt) > staleMaxAge) return;
      _entries[key] = _Entry(value.data, value.storedAt);
    });
  }

  /// Persists what is in memory. Called after a write; a failure to persist is
  /// the cache's problem, never the caller's.
  void _persist() {
    final store = _store;
    if (store == null) return;
    unawaited(store
        .save({
          for (final entry in _entries.entries)
            entry.key: (data: entry.value.data, storedAt: entry.value.storedAt),
        })
        .catchError((_) {}));
  }

  /// The last known answer for a key, however old, up to [staleMaxAge]. Only
  /// for the moment a live read has already failed.
  Object? readStale(String key) {
    final entry = _entries[key];
    if (entry == null) return null;
    if (DateTime.now().difference(entry.storedAt) > staleMaxAge) {
      _entries.remove(key);
      return null;
    }
    return entry.data;
  }

  /// A cached answer, or null when there is none or it is older than [ttl].
  Object? read(String key, {Duration? ttl}) {
    final entry = _entries[key];
    if (entry == null) return null;
    final age = DateTime.now().difference(entry.storedAt);
    if (age > (ttl ?? defaultTtl)) {
      _entries.remove(key);
      return null;
    }
    return entry.data;
  }

  void write(String key, Object? data) {
    if (_entries.length >= maxEntries && !_entries.containsKey(key)) {
      // Oldest out first. The map keeps insertion order, so the first key is
      // the oldest entry that was not rewritten since.
      _entries.remove(_entries.keys.first);
    }
    _entries[key] = _Entry(data, DateTime.now());
    _persist();
  }

  /// Drops everything under a path, used after a write so the next read is
  /// fresh instead of showing the state before it.
  ///
  /// A key is `owner|path?query`, so the path is matched after the owner
  /// prefix. Matching the whole key against the path never hit anything and
  /// left every screen showing the state from before its own save.
  void invalidate(String pathPrefix) {
    _entries.removeWhere((key, _) {
      final bar = key.indexOf('|');
      final path = bar == -1 ? key : key.substring(bar + 1);
      return path.startsWith(pathPrefix);
    });
    _persist();
  }

  void clear() {
    _entries.clear();
    final store = _store;
    if (store != null) unawaited(store.clear().catchError((_) {}));
  }

  int get size => _entries.length;

  bool get isEmpty => _entries.isEmpty;
}

class _Entry {
  _Entry(this.data, this.storedAt);

  final Object? data;
  final DateTime storedAt;
}

/// [ApiClient] with a cache in front of reads.
///
/// Writes go straight through and invalidate the paths they touch, so a screen
/// never shows the state from before its own save.
class CachedApiClient {
  CachedApiClient(this._api, {ApiCache? cache}) : _cache = cache ?? ApiCache();

  final ApiClient _api;
  final ApiCache _cache;

  ApiCache get cache => _cache;

  /// Every key carries the account it was read for. Two accounts signing in
  /// one after the other therefore cannot see each other's rows: the second
  /// account's keys are different keys, not hits.
  String _key(String path, Map<String, dynamic>? query) {
    final owner = SessionHolder.instance.userId ?? 'anonymous';
    final tail = query == null || query.isEmpty
        ? ''
        : '?${(query.keys.toList()..sort()).map((k) => '$k=${query[k]}').join('&')}';
    return '$owner|$path$tail';
  }

  /// Cached value when it is still fresh, otherwise the network.
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? query,
    Duration? ttl,
    bool forceRefresh = false,
    bool authenticated = true,
  }) async {
    final key = _key(path, query);
    if (!forceRefresh) {
      final hit = _cache.read(key, ttl: ttl);
      if (hit != null) return hit;
    }
    try {
      final data =
          await _api.get(path, query: query, authenticated: authenticated);
      _cache.write(key, data);
      return data;
    } catch (_) {
      // The network is not there. The last copy of this read is still true
      // enough to paint, and an error screen for data the person already had is
      // the worse answer.
      final stale = _cache.readStale(key);
      if (stale != null) return stale;
      rethrow;
    }
  }

  /// What the screen should call: whatever is cached comes back at once, and
  /// the fresh copy is fetched in the background and handed to [onRefreshed].
  ///
  /// With nothing cached this is a normal awaited read, so a first open behaves
  /// exactly like before.
  Future<Object?> getThenRefresh(
    String path, {
    Map<String, dynamic>? query,
    Duration? ttl,
    bool authenticated = true,
    void Function(Object? data)? onRefreshed,
  }) async {
    final key = _key(path, query);
    final hit = _cache.read(key, ttl: ttl);
    if (hit == null) {
      final data =
          await _api.get(path, query: query, authenticated: authenticated);
      _cache.write(key, data);
      return data;
    }
    // Deliberately not awaited: the caller already has an answer to paint.
    unawaited(() async {
      try {
        final fresh =
            await _api.get(path, query: query, authenticated: authenticated);
        _cache.write(key, fresh);
        onRefreshed?.call(fresh);
      } catch (_) {
        // A failed refresh leaves the cached answer on screen. The next screen
        // that needs fresh data will report the error itself.
      }
    }());
    return hit;
  }

  Future<Object?> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool authenticated = true,
    List<String> invalidates = const <String>[],
  }) async {
    final data = await _api.post(path,
        body: body, query: query, authenticated: authenticated);
    _invalidateAll(path, invalidates);
    return data;
  }

  Future<Object?> patch(String path,
      {Object? body,
      bool authenticated = true,
      List<String> invalidates = const <String>[]}) async {
    final data =
        await _api.patch(path, body: body, authenticated: authenticated);
    _invalidateAll(path, invalidates);
    return data;
  }

  Future<Object?> delete(String path,
      {Object? body,
      bool authenticated = true,
      List<String> invalidates = const <String>[]}) async {
    final data =
        await _api.delete(path, body: body, authenticated: authenticated);
    _invalidateAll(path, invalidates);
    return data;
  }

  void _invalidateAll(String path, List<String> extra) {
    for (final prefix in <String>[path, ...extra]) {
      _cache.invalidate(prefix);
    }
  }
}
