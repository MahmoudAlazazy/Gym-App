import 'dart:async';

/// A short-lived read cache, one per repository that reads something a screen
/// comes back to.
///
/// Every screen used to read the network on the way in, so moving between the
/// dashboard, the roster and the inbox was three requests each time and a slow
/// connection made the app feel broken. A read that ran a moment ago is still
/// true a moment later: this keeps it for [ttl] and hands it back, and anything
/// that writes invalidates the keys it changed, so a saved edit is never hidden
/// behind a stale list.
///
/// It is deliberately small: no persistence, no background refresh, and a
/// failure is never cached. A read that throws is not an answer.
class ReadCache {
  ReadCache({this.ttl = const Duration(seconds: 30)});

  /// How long a read stays good. Short enough that another device's change shows
  /// up on its own, long enough that a tab switch is not a request.
  final Duration ttl;

  final Map<String, _Entry> _entries = <String, _Entry>{};
  final Map<String, Future<Object?>> _inFlight = <String, Future<Object?>>{};

  /// The value for [key], from the cache when it is still good, otherwise from
  /// [load]. Two callers asking for the same key at the same time share one
  /// request instead of starting a second.
  Future<T> read<T>(String key, Future<T> Function() load) {
    final cached = _entries[key];
    if (cached != null && !cached.isStale(ttl)) {
      return Future<T>.value(cached.value as T);
    }
    final running = _inFlight[key];
    if (running != null) return running.then((value) => value as T);

    final future = load();
    _inFlight[key] = future;
    return future.then((value) {
      _entries[key] = _Entry(value, DateTime.now());
      return value;
    }).whenComplete(() => _inFlight.remove(key));
  }

  /// Forgets one key: what a write to that resource calls.
  void invalidate(String key) {
    _entries.remove(key);
    _inFlight.remove(key);
  }

  /// Forgets every key that starts with [prefix], for a write that touches a
  /// family of reads (`thread:`, `client:`).
  void invalidatePrefix(String prefix) {
    _entries.removeWhere((key, _) => key.startsWith(prefix));
    _inFlight.removeWhere((key, _) => key.startsWith(prefix));
  }

  void clear() {
    _entries.clear();
    _inFlight.clear();
  }

  /// How many reads are held. For tests and for a debug screen.
  int get size => _entries.length;
}

class _Entry {
  _Entry(this.value, this.at);

  final Object? value;
  final DateTime at;

  bool isStale(Duration ttl) => DateTime.now().difference(at) > ttl;
}
