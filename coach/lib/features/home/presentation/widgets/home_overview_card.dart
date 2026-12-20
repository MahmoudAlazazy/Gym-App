import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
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
  const HomeOverviewCard({super.key, required this.today, required this.minutes});

  final List<Assignment> today;
  final int minutes;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final clients = {for (final row in today) row.clientId}.length;
    final now = AppClock.now();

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
