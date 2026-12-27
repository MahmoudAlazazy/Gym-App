/// The one place the app reads the current time.
///
/// A screen that shows "today", a greeting or a date has to agree with the data
/// it is showing, and a photograph of that screen has to come out the same on
/// every run. Both come from here: the app asks [now], and a test pins the
/// answer with [freeze] so a screen is never photographed at whatever time the
/// machine happened to be at.
abstract final class AppClock {
  static DateTime Function() _read = DateTime.now;

  /// The current moment, as the app sees it.
  static DateTime now() => _read();

  /// Pins the clock to [at] until [unfreeze] is called.
  static void freeze(DateTime at) => _read = () => at;

  /// Hands the clock back to the device.
  static void unfreeze() => _read = DateTime.now;
}
