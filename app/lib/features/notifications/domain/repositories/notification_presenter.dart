/// What the app may do with the phone's notification surface: ask to use it,
/// and put one line on it.
///
/// A port, so nothing above the data layer touches the plugin: a test passes a
/// presenter that records, and the real one is the only place a platform
/// channel is called.
abstract interface class NotificationPresenter {
  /// Asks for permission to show notifications.
  ///
  /// Called at a moment when the app has something to tell him - an application
  /// sent, a receipt sent - never on first launch, where a phone asking before
  /// the app has said anything is a prompt he has no reason to accept. Returns
  /// whether the phone will show them. Never throws: a refusal, an old phone
  /// and a platform that cannot answer all mean no, and none of them is a
  /// failure of the action that triggered the ask.
  Future<bool> ensurePermission();

  /// Puts one notification on the shade, and reports whether the phone took it.
  ///
  /// Used while the app is open, so a row that lands in the table does not pass
  /// unseen. [id] is the row's own id, so the same row cannot stack twice.
  /// Never throws, for the same reason as [ensurePermission].
  Future<bool> present({
    required String id,
    required String title,
    String? body,
  });
}
