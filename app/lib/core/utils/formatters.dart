/// Small formatters, so the app does not need `intl` for milestone 1.
abstract final class Formatters {
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun'
  ];

  /// The same two lists in Arabic. A date is not a proper noun, so an Arabic
  /// screen gets Arabic month and weekday names rather than "Dec" and "Sun".
  static const List<String> _monthsAr = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const List<String> _weekdaysAr = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  /// 129900 -> "$1,299"
  static String money(int cents, {String symbol = r'$'}) {
    final whole = cents ~/ 100;
    final text = whole.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+$)'),
          (m) => '${m[1]},',
        );
    return '$symbol$text';
  }

  /// 49900 (minor units) -> "EGP 499" in English, "499 ج.م" in Arabic.
  ///
  /// The currency belongs to the reader's language: a Latin "EGP" inside an
  /// Arabic card is the same defect as an English specialty under a name.
  /// Thousands stay comma-separated, and the amount comes before the currency
  /// in Arabic because that is how it is written there.
  static String egp(int minorUnits, {bool arabic = false}) {
    final whole = minorUnits ~/ 100;
    final text = whole.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+$)'),
          (m) => '${m[1]},',
        );
    return arabic ? '$text ج.م' : 'EGP $text';
  }

  /// 4200 -> "4,200". Counts use the same thousands separator as prices.
  static String count(int value) => value.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+$)'),
        (m) => '${m[1]},',
      );

  /// 4200 -> "4.2 ألف". The count is Arabic like the rest of the screen; a
  /// Latin "k" was the only Latin left on the coaches page.
  /// A count short enough for a card: 4200 is "4.2K" in English and "4.2 ألف"
  /// in Arabic. The unit belongs to the reader's language, not to the number.
  static String compact(int value, {bool arabic = true}) {
    if (value >= 1000) {
      final k = value / 1000;
      return '${k.toStringAsFixed(k >= 10 ? 0 : 1)}${arabic ? ' ألف' : 'K'}';
    }
    return '$value';
  }

  static String weekdayShort(DateTime date, {bool arabic = false}) =>
      (arabic ? _weekdaysAr : _weekdays)[date.weekday - 1];

  static String dayNumber(DateTime date) => '${date.day}';

  /// Just the month: "Dec", or "ديسمبر" on an Arabic screen.
  static String monthName(DateTime date, {bool arabic = false}) =>
      (arabic ? _monthsAr : _months)[date.month - 1];

  static String dateShort(DateTime date, {bool arabic = false}) =>
      '${(arabic ? _monthsAr : _months)[date.month - 1]} ${date.day}';

  /// 45 -> "45 min", or "45 دقيقة" on an Arabic screen.
  static String minutes(int? value, {bool arabic = false}) =>
      value == null ? '' : (arabic ? '$value دقيقة' : '$value min');
}
