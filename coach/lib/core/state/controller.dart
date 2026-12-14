import 'package:flutter/foundation.dart';

/// A screen's state: whether it is working, and what went wrong if it is not.
///
/// A failure is never swallowed: the screen shows it, and it is kept apart from
/// "the read worked and there is nothing", which are different truths.
abstract class Controller extends ChangeNotifier {
  bool _busy = false;
  Object? _failure;
  bool _disposed = false;

  bool get busy => _busy;
  Object? get failure => _failure;
  bool get hasFailed => _failure != null;

  /// Runs one unit of work with the busy flag and the failure slot around it.
  /// Returns false when it threw, and keeps the error for the screen.
  Future<bool> run(Future<void> Function() action) async {
    _busy = true;
    _failure = null;
    _notify();
    var ok = true;
    try {
      await action();
    } catch (error) {
      _failure = error;
      ok = false;
    } finally {
      _busy = false;
      _notify();
    }
    return ok;
  }

  void clearFailure() {
    if (_failure == null) return;
    _failure = null;
    _notify();
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
