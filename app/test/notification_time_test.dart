import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/features/notifications/presentation/notification_time.dart';
import 'package:gym_app/l10n/generated/app_localizations_ar.dart';
import 'package:gym_app/l10n/generated/app_localizations_en.dart';

/// A timestamp has to read like a person wrote it: the day word and the time for
/// today and yesterday, day and month before that, in the reader's language.
void main() {
  final en = AppLocalizationsEn();
  final ar = AppLocalizationsAr();
  final now = DateTime(2026, 12, 14, 9, 30);

  test('today and yesterday carry the day word and the time', () {
    expect(notificationTime(en, DateTime(2026, 12, 14, 8, 5), now: now),
        'Today 08:05');
    expect(notificationTime(en, DateTime(2026, 12, 13, 20, 40), now: now),
        'Yesterday 20:40');
  });

  test('older ones carry the day and the month', () {
    expect(
        notificationTime(en, DateTime(2026, 12, 3, 20, 40), now: now), '3 Dec');
    expect(notificationTime(en, DateTime(2026, 11, 30), now: now), '30 Nov');
  });

  test('Arabic reads as Arabic, not as the English words', () {
    expect(notificationTime(ar, DateTime(2026, 12, 14, 8, 5), now: now),
        'النهارده 08:05');
    expect(notificationTime(ar, DateTime(2026, 12, 13, 20, 40), now: now),
        'امبارح 20:40');
    expect(notificationTime(ar, DateTime(2026, 12, 3), now: now), '3 ديسمبر');
  });

  test('a date in the future still reads, and never as a negative day', () {
    expect(notificationTime(en, DateTime(2026, 12, 20), now: now), '20 Dec');
  });
}
