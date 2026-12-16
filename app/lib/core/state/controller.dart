import 'package:flutter/widgets.dart';

/// How this app does state, decided once.
///
/// There is no state-management package in this project, on purpose: the build
/// has no network, the pub cache holds none of them, and Flutter's own
/// [ChangeNotifier] plus [InheritedNotifier] covers what the screens need. A
/// feature puts one controller class next to its screens, that controller calls
/// use cases and nothing else, and the widget tree reads it through
/// [ControllerScope]. Anything a widget needs for itself and nothing else (a
/// chip being selected, a field having focus) stays a local `setState`.
///
/// The rule that keeps this clean: controllers live in `presentation`, import
/// no data source and no Supabase client, and hold no widget or BuildContext.
abstract class Controller extends ChangeNotifier {
  bool _busy = false;
  Object? _failure;

  /// True while an async action this controller started is still running.
  bool get busy => _busy;

  /// The last failure, cleared by [clearFailure] or by the next action.
  Object? get failure => _failure;

  /// Runs [action] with [busy] set, and records whatever it throws.
  ///
  /// The caller decides how to show the failure; this only makes sure one is
  /// never swallowed.
  Future<bool> run(Future<void> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _failure = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      _failure = e;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void clearFailure() {
    if (_failure == null) return;
    _failure = null;
    notifyListeners();
  }
}

/// Hands a controller to a subtree and rebuilds its dependants when it notifies.
class ControllerScope<T extends ChangeNotifier> extends InheritedNotifier<T> {
  const ControllerScope({
    super.key,
    required T controller,
    required super.child,
  }) : super(notifier: controller);

  static T of<T extends ChangeNotifier>(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<ControllerScope<T>>();
    assert(scope?.notifier != null, 'No ControllerScope<$T> above this widget');
    return scope!.notifier!;
  }
}
