import 'package:flutter/widgets.dart';

import 'session_gate.dart';

/// The last place the app decided to open, kept where the router can read it.
///
/// The splash asks the gate once, and the router needs the same answer to guard
/// a screen that is opened by name later. Holding it here means one decision per
/// launch instead of one per navigation, and the two can never disagree.
class SessionDecisionStore extends ValueNotifier<SessionDecision?> {
  SessionDecisionStore() : super(null);

  void record(SessionDecision decision) => value = decision;
}

/// Hands the store to the tree, so the splash can record what the router reads.
class SessionScope extends InheritedWidget {
  const SessionScope({super.key, required this.store, required super.child});

  final SessionDecisionStore store;

  static SessionDecisionStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SessionScope>()?.store;

  @override
  bool updateShouldNotify(SessionScope oldWidget) => store != oldWidget.store;
}
