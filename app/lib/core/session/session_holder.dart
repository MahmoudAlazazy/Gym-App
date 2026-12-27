/// The one place the client app remembers who is signed in.
///
/// The token store keeps the tokens, not the person, and several parts of the
/// app need the user's id synchronously: a form-check clip is stored under his
/// id, and the clip gateway asks for it before it does anything. The id is set
/// the moment a sign-in or a restore reads the user back, and cleared on sign
/// out, so there is a single copy of the answer rather than one per feature.
class SessionHolder {
  SessionHolder._();

  static final SessionHolder instance = SessionHolder._();

  String? _userId;

  /// The signed-in user's id, or null when nobody is signed in.
  String? get userId => _userId;

  bool get isSignedIn => _userId != null;

  /// Called after the id is set, so whoever needs a token for this account
  /// (the push registrar) can register it without every sign-in path knowing.
  static void Function()? onSignedIn;

  void signedIn(String userId) {
    _userId = userId;
    onSignedIn?.call();
  }

  /// Called after the id is cleared, so whoever holds per-account data (the
  /// read cache) can drop it. The cache is the reason this exists: a second
  /// account must never be answered from the first one's rows.
  static void Function()? onSignedOut;

  void signedOut() {
    _userId = null;
    onSignedOut?.call();
  }
}
