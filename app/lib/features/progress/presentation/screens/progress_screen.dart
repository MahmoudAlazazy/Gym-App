import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/demo_badge.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/week_days.dart';
import '../../domain/entities/progress_summary.dart';
import '../progress_controller.dart';

/// Progress: what was actually logged, from `workout_logs`.
///
/// The empty state distinguishes the two reasons a week can look empty: nothing
/// logged yet, or the read failed and the screen says why. A silent zero would
/// read as "you did nothing", which is not the same thing.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key, this.controller});

  final ProgressController? controller;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    if (controller != null && !controller.isDemo) {
      controller.load();
    }
  }

  ProgressSummary get _view => widget.controller?.summary ?? _demoSummary(AppLocalizations.of(context));

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null || controller.isDemo) return _body(demo: true);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => _body(demo: false),
    );
  }

  Widget _body({required bool demo}) {
    final l = AppLocalizations.of(context);
    final controller = widget.controller;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 34, 12, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(l.progressTitle,
                        style: AppTypography.screenTitle.copyWith(fontSize: 26, height: 0.95)),
                  ),
                  if (demo) DemoBadge(text: l.demoBadge),
                ],
              ),
              const SizedBox(height: 18),
              if (controller?.failure != null)
                _error(l, '${l.progressFailed} ${controller!.failure}')
              else if (_view.isEmpty)
                _empty(l)
              else ...[
                _stats(l),
                const SizedBox(height: 14),
                _week(l),
                const SizedBox(height: 14),
                _sessions(l),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _stats(AppLocalizations l) {
    return Row(
      children: [
        Expanded(
            child: _stat(l.exercisesCountLabel(_view.sessions.length),
                '${_view.sessions.length}')),
        const SizedBox(width: 10),
        Expanded(
            child:
                _stat(l.setsCountLabel(_view.totalSets), '${_view.totalSets}')),
        const SizedBox(width: 10),
        Expanded(child: _stat(l.progressVolume, _volume(_view.totalVolumeKg))),
      ],
    );
  }

  Widget _stat(String label, String value) => Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScriptText(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title.copyWith(fontSize: 19, height: 1.05)),
            const SizedBox(height: 2),
            Text(label,
                style: AppTypography.caption.copyWith(fontSize: 10.5, color: AppColors.textMuted)),
          ],
        ),
      );

  Widget _week(AppLocalizations l) {
    final max = _view.weekSets.fold<int>(0, (m, v) => v > m ? v : m);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // No letter spacing on an Arabic line: it breaks the joins and makes
          // الأسبوع read as if it were a different word.
          Text(l.progressThisWeek,
              style: AppTypography.label
                  .copyWith(fontSize: 10.5, letterSpacing: 0, color: AppColors.textMuted)),
          const SizedBox(height: 12),
          SizedBox(
            height: 80,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++) ...[
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: max == 0 ? 2 : 6 + 50 * (_view.weekSets[i] / max),
                          decoration: BoxDecoration(
                            color: _view.weekSets[i] == 0 ? AppColors.surfaceRaised : AppColors.red,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(WeekDays.short(l, i),
                            style: AppTypography.caption
                                .copyWith(fontSize: 9.5, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  if (i < 6) const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sessions(AppLocalizations l) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.progressRecent,
            style: AppTypography.sectionTitle.copyWith(fontSize: 15)),
        const SizedBox(height: 10),
        for (final session in _view.sessions) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ScriptText(session.title,
                          style: AppTypography.title.copyWith(fontSize: 15)),
                      const SizedBox(height: 3),
                      ScriptText(
                        '${l.setsOnly(session.sets)} · ${_volume(session.volumeKg)}',
                        style: AppTypography.caption.copyWith(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                ScriptText(
                  '${session.completedAt.day}/${session.completedAt.month}',
                  style: AppTypography.label.copyWith(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _empty(AppLocalizations l) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.hairline),
        ),
        child: EmptyState(
          icon: Icons.show_chart_rounded,
          title: l.progressEmpty,
        ),
      );

  Widget _error(AppLocalizations l, String message) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x55E6171F)),
        ),
        child: LoadErrorState(
          title: l.loadErrorTitle,
          message: message,
          retryLabel: l.retry,
          onRetry: widget.controller?.busy ?? true ? null : () => widget.controller!.load(),
        ),
      );
}

/// Tonnes once the number gets long, so the stat never truncates mid-number.
/// The unit is Arabic: a Latin "t" inside an Arabic line is the one thing the
/// audit is there to catch, and it slipped through here.
String _volume(double kg) =>
    kg >= 1000 ? '${(kg / 1000).toStringAsFixed(1)} طن' : '${kg.round()} كجم';



/// What the screen shows with no backend: a week of sets and two sessions, so
/// the layout is reviewable and the badge says none of it is real.
ProgressSummary _demoSummary(AppLocalizations l) => ProgressSummary(
  sessions: [
    ProgressSession(
      completedAt: DateTime(2026, 12, 12),
      title: l.demoPushDay,
      sets: 16,
      volumeKg: 4120,
    ),
    ProgressSession(
      completedAt: DateTime(2026, 12, 10),
      title: l.demoPullDay,
      sets: 14,
      volumeKg: 3650,
    ),
  ],
  totalSets: 30,
  totalVolumeKg: 7770,
  weekSets: const [0, 6, 0, 8, 0, 9, 7],
);
