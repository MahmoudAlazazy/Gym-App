import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../programs/presentation/screens/programs_screen.dart';
import '../../../sessions/domain/coach_session.dart';

/// The dashboard's day card: the date, what is booked, and the way to the
/// schedule.
///
/// It used to be five private methods inside an 800-line screen. Nothing about
/// what it draws changed when it moved.
class HomeOverviewCard extends StatelessWidget {
  const HomeOverviewCard({
    super.key,
    required this.today,
    required this.minutes,
    this.next,
    this.onSchedule,
  });

  final List<Assignment> today;
  final int minutes;

  /// The first session on his calendar after today, when there is one. A
  /// session later today is already in `today`, so it is not repeated here.
  final Assignment? next;

  /// Opens the screen that books a session. Null on a surface with no way to
  /// write, which leaves the button out rather than drawing a dead one.
  final VoidCallback? onSchedule;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final clients = {for (final row in today) row.clientId}.length;
    final now = AppClock.now();
    // A session later today is already drawn above, and one in the past is not
    // "next": only a later day counts.
    final upcoming = next != null &&
            next!.scheduledFor.isAfter(now) &&
            !_sameDay(next!.scheduledFor, now)
        ? next
        : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF1C0A0C), Color(0xFF0E0E0E)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x55E6171F)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 3, height: 15, color: AppColors.red),
              const SizedBox(width: 8),
              Text(l.todaysOverview,
                  style: AppTypography.sectionTitle.copyWith(fontSize: 15)),
              const Spacer(),
              if (onSchedule != null) _bookButton(l),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _dateChip(l, now),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.todaysSessionsTitle,
                        style: AppTypography.title.copyWith(fontSize: 13.5)),
                    const SizedBox(height: 7),
                    // A day with nothing booked says so once. The two lines it
                    // would otherwise draw both read zero, which looks like the
                    // coach has no clients at all.
                    if (today.isEmpty)
                      _line(Icons.event_busy_rounded, l.todaysNoSessions)
                    else ...[
                      _line(Icons.people_alt_rounded,
                          l.clientsCountLabel(clients)),
                      if (minutes > 0) ...[
                        const SizedBox(height: 5),
                        _line(Icons.schedule_rounded,
                            l.estimatedTimeLabel(_duration(l, minutes))),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _scheduleButton(context, l),
            ],
          ),
          // The next session gets the card's full width: inside the column
          // beside the date chip it was cut to "أحمد سيد · 14…", which names
          // neither the day nor the time.
          if (upcoming != null) ...[
            const SizedBox(height: 11),
            _scriptLine(
              Icons.event_available_rounded,
              '${l.nextSessionLabel} · ${upcoming.clientName} · '
              '${DateLabels.day(l, upcoming.scheduledFor)} '
              '${DateLabels.time(upcoming.scheduledFor)}',
            ),
          ],
        ],
      ),
    );
  }

  Widget _dateChip(AppLocalizations l, DateTime day) {
    return Container(
      width: 56,
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF01A22), Color(0xFFB31119)]),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: [
          Text(
            DateLabels.weekday(l, day.weekday).toUpperCase(),
            style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: .4),
          ),
          Text(
            '${day.day}',
            style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                height: 1.15),
          ),
          Text(
            DateLabels.month(l, day.month).toUpperCase(),
            style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: .4),
          ),
        ],
      ),
    );
  }

  Widget _line(IconData icon, String text) {
    // As many lines as the sentence needs: "No sessions today" is longer than
    // the Arabic and was cut to "No ses…" beside the schedule button. The row
    // still takes one line when the text fits, so nothing moves for a day that
    // has sessions.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 14, color: AppColors.textMuted),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption
                  .copyWith(fontSize: 11.5, color: const Color(0xFFD6D6D8))),
        ),
      ],
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Books a session: the one action the day card was missing, since everything
  /// on it is a session.
  Widget _bookButton(AppLocalizations l) {
    return GestureDetector(
      onTap: onSchedule,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0x66E6171F)),
        ),
        child: Row(
          children: [
            const Icon(Icons.add_rounded, size: 14, color: AppColors.red),
            const SizedBox(width: 3),
            Text(l.scheduleShort,
                style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.red)),
          ],
        ),
      ),
    );
  }

  /// The same row as [_line], for a sentence with a client's name in it: the
  /// name keeps its own direction instead of being read backwards inside an
  /// Arabic line.
  Widget _scriptLine(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 14, color: AppColors.textMuted),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: ScriptText(text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption
                  .copyWith(fontSize: 11.5, color: const Color(0xFFD6D6D8))),
        ),
      ],
    );
  }

  Widget _scheduleButton(BuildContext context, AppLocalizations l) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
            builder: (_) => const ProgramsScreen(initialIndex: 1)),
      ),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFFF01A22), Color(0xFFC91521)]),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          children: [
            Text(l.viewSchedule,
                style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded,
                size: 15, color: Colors.white),
          ],
        ),
      ),
    );
  }

  String _duration(AppLocalizations l, int minutes) {
    if (minutes <= 0) return '0';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    final parts = <String>[
      if (hours > 0) l.durationHours('$hours'),
      if (rest > 0) l.durationMinutes('$rest'),
    ];
    return parts.join(' ');
  }
}
