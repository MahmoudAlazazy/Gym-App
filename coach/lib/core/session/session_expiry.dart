import 'dart:async';

/// The one place a refresh that cannot happen says so.
///
/// `ApiClient` keeps its refresh on a field and calls this when the pair cannot
/// be renewed: the tokens are already cleared by then, and the session layer has
/// to hear it, not wait for the next launch.
///
/// It is created by the app that owns it and handed to the client and the
/// session together ([AppScope]); there is no static one, so a second app in the
/// same process - a test, a second engine - gets its own and cannot inherit a
/// session that ended in another.
class SessionExpiry {
  SessionExpiry();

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
