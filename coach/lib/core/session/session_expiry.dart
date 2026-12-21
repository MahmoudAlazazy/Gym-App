import 'dart:async';

/// The one place a refresh that cannot happen says so.
///
/// `ApiClient` keeps its refresh on a field and calls this when the pair cannot
/// be renewed: the tokens are already cleared by then, and the session layer has
/// to hear it, not wait for the next launch. One instance is enough because the
/// app builds one client.
class SessionExpiry {
  SessionExpiry();

  /// The app's own, the one the client announces to.
  static final SessionExpiry instance = SessionExpiry();

  final StreamController<void> _controller = StreamController<void>.broadcast();

  /// Fires once per failed refresh.
  Stream<void> get onExpired => _controller.stream;

  /// Called by the client. A no-op after [close], so a late refresh in a test
  /// that has already torn down cannot throw.
  void announce() {
    if (_controller.isClosed) return;
    _controller.add(null);
  }

  Future<void> close() => _controller.close();
}
