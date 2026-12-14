/// Small formatters, so the app does not need `intl` for milestone 1.
abstract final class Formatters {
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const List<String> _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// 129900 -> "$1,299"
  static String money(int cents, {String symbol = r'$'}) {
    final whole = cents ~/ 100;
    final text = whole.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+$)'),
          (m) => '${m[1]},',
        );
    return '$symbol$text';
  }

  /// 49900 (minor units) -> "EGP 499". The whole app shows EGP this way:
  /// the currency code before the amount, a space between them, thousands
  /// separated by a comma.
  static String egp(int minorUnits) {
    final whole = minorUnits ~/ 100;
    final text = whole.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+$)'),
          (m) => '${m[1]},',
        );
    return 'EGP $text';
  }

  /// 4200 -> "4,200". Counts use the same thousands separator as prices.
  static String count(int value) => value.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+$)'),
        (m) => '${m[1]},',
      );

  /// 4200 -> "4.2 ألف". The count is Arabic like the rest of the screen; a
  /// Latin "k" was the only Latin left on the coaches page.
  static String compact(int value) {
    if (value >= 1000) {
      final k = value / 1000;
      return '${k.toStringAsFixed(k >= 10 ? 0 : 1)} ألف';
    }
    return '$value';
  }

  static String weekdayShort(DateTime date) => _weekdays[date.weekday - 1];

  static String dayNumber(DateTime date) => '${date.day}';

  static String dateShort(DateTime date) => '${_months[date.month - 1]} ${date.day}';

  /// 45 -> "45 min"
  static String minutes(int? value) => value == null ? '' : '$value min';
}
