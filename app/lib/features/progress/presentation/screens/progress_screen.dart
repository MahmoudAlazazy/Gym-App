import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/pull_to_refresh.dart';
import '../../../../core/utils/week_days.dart';
import '../../domain/entities/progress_summary.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../progress_cubit.dart';

/// Progress: what was actually logged, from `workout_logs`.
///
/// The empty state distinguishes the two reasons a week can look empty: nothing
/// logged yet, or the read failed and the screen says why. A silent zero would
/// read as "you did nothing", which is not the same thing.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key, this.controller});

  final ProgressCubit? controller;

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

  /// The last summary the cubit emitted. The helpers below read it the way the
  /// old controller getter was read, so the widgets stay exactly as they were.
  ProgressSummary? _stateSummary;
  bool _busy = false;

  /// The numbers on the page. With no backend the screen keeps its demo week
  /// (the golden and the demo build read it); with a backend, a read that has
  /// not answered yet is [ProgressSummary.empty], never a made-up week.
  ProgressSummary get _view =>
      _stateSummary ??
      (widget.controller == null || widget.controller!.isDemo
          ? _demoSummary(AppLocalizations.of(context))
          : ProgressSummary.empty);

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null || controller.isDemo) return _body(demo: true);
    return BlocBuilder<ProgressCubit, ProgressState>(
      bloc: controller,
      builder: (context, state) => _body(demo: false, state: state),
    );
  }

  Widget _body({required bool demo, ProgressState? state}) {
    _stateSummary = state?.summary;
    _busy = state?.busy ?? false;
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: PullToRefresh(
          onRefresh: widget.controller?.load,
          child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(12, 34, 12, 84),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(l.progressTitle,
                        style: AppTypography.screenTitle
                            .copyWith(fontSize: 26, height: 0.95)),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (state?.failure != null)
                _error(l, loadFailureText(l, state!.failure!).message)
              else if (_busy && _stateSummary == null)
                _loading()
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
        )),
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
        Expanded(
            child: _stat(
                l.progressVolume,
                _volume(_view.totalVolumeKg,
                    arabic:
                        Localizations.localeOf(context).languageCode == 'ar'))),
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
            // A tonnage like 33.4 طن is wider than the card at 19pt, and an
            // ellipsis in a stat is a number the reader cannot use. Shrink the
            // line to fit instead of truncating it.
            SizedBox(
              height: 20,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: ScriptText(value,
                    maxLines: 1,
                    style: AppTypography.title
                        .copyWith(fontSize: 19, height: 1.05)),
              ),
            ),
            const SizedBox(height: 2),
            Text(label,
                style: AppTypography.caption
                    .copyWith(fontSize: 10.5, color: AppColors.textMuted)),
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
              style: AppTypography.label.copyWith(
                  fontSize: 10.5,
                  letterSpacing: 0,
                  color: AppColors.textMuted)),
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
                          height:
                              max == 0 ? 2 : 6 + 50 * (_view.weekSets[i] / max),
                          decoration: BoxDecoration(
                            color: _view.weekSets[i] == 0
                                ? AppColors.surfaceRaised
                                : AppColors.red,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(WeekDays.short(l, i),
                            style: AppTypography.caption.copyWith(
                                fontSize: 9.5, color: AppColors.textMuted)),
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
                        '${l.setsOnly(session.sets)} · ${_volume(session.volumeKg, arabic: Localizations.localeOf(context).languageCode == 'ar')}',
                        style: AppTypography.caption.copyWith(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                ScriptText(
                  '${session.completedAt.day}/${session.completedAt.month}',
                  style: AppTypography.label
                      .copyWith(fontSize: 12, color: AppColors.textMuted),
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

  /// The read has not answered yet. Nothing is drawn that could be mistaken for
  /// a number: just the app's own spinner, centred where the content will be.
  Widget _loading() => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: AppColors.red),
          ),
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
          onRetry: _busy
              ? null
              : () => widget.controller!.load(),
        ),
      );
}

/// Tonnes once the number gets long, so the stat never truncates mid-number.
/// The unit is Arabic: a Latin "t" inside an Arabic line is the one thing the
/// audit is there to catch, and it slipped through here.
String _volume(double kg, {required bool arabic}) => kg >= 1000
    ? '${(kg / 1000).toStringAsFixed(1)} ${arabic ? 'طن' : 't'}'
    : '${kg.round()} ${arabic ? 'كجم' : 'kg'}';

/// What the screen shows with no backend: a fortnight of logged sessions, so the
/// layout is reviewable with a list that actually reaches the bottom of the
/// screen, and the badge says none of it is real.
///
/// Two sessions left a third of the screen black, which reads as a screen that
/// failed to load rather than a short history. These are the same three days
/// repeated across two weeks with plausible sets and tonnage, and the totals are
/// their sum so the stats and the list never disagree.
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
        ProgressSession(
          completedAt: DateTime(2026, 12, 8),
          title: l.demoLegsDay,
          sets: 18,
          volumeKg: 5240,
        ),
        ProgressSession(
          completedAt: DateTime(2026, 12, 6),
          title: l.demoFullBody,
          sets: 15,
          volumeKg: 3980,
        ),
        ProgressSession(
          completedAt: DateTime(2026, 12, 4),
          title: l.demoPushDay,
          sets: 16,
          volumeKg: 4010,
        ),
        ProgressSession(
          completedAt: DateTime(2026, 12, 2),
          title: l.demoPullDay,
          sets: 13,
          volumeKg: 3480,
        ),
        ProgressSession(
          completedAt: DateTime(2026, 11, 30),
          title: l.demoLegsDay,
          sets: 17,
          volumeKg: 5060,
        ),
        ProgressSession(
          completedAt: DateTime(2026, 11, 28),
          title: l.demoPushDay,
          sets: 15,
          volumeKg: 3890,
        ),
      ],
      totalSets: 124,
      totalVolumeKg: 33430,
      weekSets: const [0, 6, 0, 8, 0, 9, 7],
    );
