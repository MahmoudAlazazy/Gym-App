import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../../core/ui/theme/app_colors.dart';
import '../../../../../core/ui/theme/app_typography.dart';
import '../../domain/analysis_report.dart';
import '../../domain/pattern.dart';
import '../form_check_analysis_text.dart';

/// The report, on the client's own screen, in the client app's own theme.
///
/// It is the same information the coach's workspace shows him, in the order a
/// client can use: what the clip was, what the rules found and when, what went
/// right, what to do next, and what the analysis could not see.
class FormCheckReport extends StatelessWidget {
  const FormCheckReport({
    super.key,
    required this.report,
    required this.text,
    required this.exerciseName,
  });

  final AnalysisReport report;
  final FormCheckAnalysisText text;
  final String exerciseName;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pattern = MovementPattern.values.firstWhere(
      (value) => value.name == report.pattern,
      orElse: () => MovementPattern.generic,
    );
    final issues = report.orderedIssues;
    final positives = report.positives.map(text.positive).toList(growable: false);
    final fixes = report.improvements.map(text.improvement).toList(growable: false);
    final limitations = report.limitations.map(text.limitation).toList(growable: false);
    final name = exerciseName.isEmpty ? report.exerciseLabel : exerciseName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Text(l.exerciseWord,
            style: AppTypography.label
                .copyWith(fontSize: 12, color: AppColors.textMuted)),
        const SizedBox(height: 6),
        _chip(name.isEmpty ? text.patternLabel(pattern) : name),
        const SizedBox(height: 12),
        _card(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    report.isGeneral ? l.formCheckGeneralNotes : l.formCheckAnalysisTitle,
                    style: AppTypography.label
                        .copyWith(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
                _chip(
                  '${text.patternLabel(pattern)} · ${_reps(report.repetitionCount)}',
                  muted: true,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${l.formCheckAnalysisOnPhone} · ${_duration(report.clipDuration)} · ${_frames(report.poseFrames)}',
              style: AppTypography.subtitle
                  .copyWith(fontSize: 12, color: AppColors.textDim),
            ),
          ],
        ),
        if (issues.isNotEmpty) ...[
          const SizedBox(height: 12),
          _card(
            children: [
              _cardTitle(l.formCheckMistakes),
              const SizedBox(height: 4),
              for (final issue in issues)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: _severityColor(issue.severity),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          text.issueTitle(issue.code),
                          style: AppTypography.label.copyWith(fontSize: 13),
                        ),
                      ),
                      Text(
                        text.stamp(issue.timestampMs),
                        style: AppTypography.subtitle
                            .copyWith(fontSize: 11.5, color: AppColors.textDim),
                      ),
                      const SizedBox(width: 8),
                      _chip(text.severity(issue.severity), muted: true),
                    ],
                  ),
                ),
            ],
          ),
        ],
        if (positives.isNotEmpty) ...[
          const SizedBox(height: 12),
          _card(
            children: [
              _cardTitle(l.formCheckGood),
              const SizedBox(height: 4),
              for (final line in positives)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline,
                          size: 16, color: AppColors.green),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(line,
                            style: AppTypography.label.copyWith(fontSize: 13)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
        if (fixes.isNotEmpty) ...[
          const SizedBox(height: 12),
          _card(
            children: [
              _cardTitle(l.formCheckWhatToFix),
              const SizedBox(height: 4),
              for (final line in fixes)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 5),
                        child: Icon(Icons.change_history,
                            size: 12, color: AppColors.red),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(line,
                            style: AppTypography.label.copyWith(fontSize: 13)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
        if (limitations.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, size: 15, color: AppColors.textDim),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    limitations.join(' '),
                    style: AppTypography.subtitle
                        .copyWith(fontSize: 12, height: 1.5, color: AppColors.textDim),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (issues.isEmpty && report.repetitionCount == 0) ...[
          const SizedBox(height: 10),
          Text(
            l.formCheckNoReps,
            style: AppTypography.subtitle.copyWith(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ],
    );
  }

  Widget _card({required List<Widget> children}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  Widget _cardTitle(String value) => Text(
        value,
        style: AppTypography.label
            .copyWith(fontSize: 12.5, color: AppColors.textMuted, fontWeight: FontWeight.w600),
      );

  Widget _chip(String value, {bool muted = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: muted ? AppColors.surfaceRaised : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Text(
          value,
          style: AppTypography.label.copyWith(
            fontSize: 11.5,
            color: muted ? AppColors.textSecondary : AppColors.textPrimary,
          ),
        ),
      );

  Color _severityColor(IssueSeverity severity) => switch (severity) {
        IssueSeverity.major => AppColors.red,
        IssueSeverity.moderate => AppColors.gold,
        IssueSeverity.note => AppColors.textDim,
      };

  String _reps(int count) =>
      text.arabic ? '$count تكرار' : (count == 1 ? '1 rep' : '$count reps');

  String _frames(int count) =>
      text.arabic ? '$count إطار' : (count == 1 ? '1 frame' : '$count frames');

  String _duration(Duration duration) {
    final seconds = duration.inMilliseconds / 1000;
    final suffix = text.arabic ? ' ث' : 's';
    if (seconds < 10) return '${seconds.toStringAsFixed(1)}$suffix';
    return '${seconds.round()}$suffix';
  }
}
