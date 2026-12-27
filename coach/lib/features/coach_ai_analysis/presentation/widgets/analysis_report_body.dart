import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/analysis_report.dart';
import '../analysis_text.dart';
import 'analysis_review_section.dart';
import 'analysis_timeline.dart';
import '../analysis_cubit.dart';
import 'analysis_findings.dart';

/// Everything the report says under the video: what blocked the analysis, what
/// it found, and the line back to the frame each finding came from.
List<Widget> analysisReportBody(
  BuildContext context,
  AnalysisText text,
  AnalysisReport report,
  AnalysisCubit cubit,
  void Function(Duration position) onSeek, {
  required Duration position,
  Duration? duration,
  required Future<bool> Function(String) onSend,
}) {
  final l = AppLocalizations.of(context);
  final blocked = report.limitations.where((limitation) => limitation.blocksAnalysis);
  return [
    if (blocked.isNotEmpty)
      SectionCard(
        title: l.analysisLimitations,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final limitation in blocked)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: ScriptText(
                  text.limitation(limitation),
                  style: AppTypography.bodyText.copyWith(fontSize: 13),
                ),
              ),
            const SizedBox(height: 8),
            PrimaryButton(
              label: l.analysisRetry,
              onPressed: cubit.canAnalyse ? () => cubit.analyse() : null,
            ),
          ],
        ),
      )
    else ...[
      _summary(l, text, report),
      const SizedBox(height: 12),
      SectionCard(
        title: l.analysisTimeline,
        child: AnalysisTimeline(
          report: report,
          position: position,
          duration: duration ?? report.clipDuration,
          onSeek: onSeek,
          onIssueTap: (issue) => onSeek(Duration(milliseconds: issue.timestampMs)),
          stampLabel: text.stamp,
        ),
      ),
      const SizedBox(height: 12),
      AnalysisFindings(cubit: cubit, text: text, report: report, onSeek: onSeek),
      if (report.positives.isNotEmpty || report.improvements.isNotEmpty) ...[
        const SizedBox(height: 12),
        SectionCard(
          title: l.analysisObservations,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final code in report.positives)
                _bullet(text.positive(code), AppColors.greenBright),
              for (final code in report.improvements)
                _bullet(text.improvement(code), AppColors.gold),
            ],
          ),
        ),
      ],
      if (report.limitations.where((l) => !l.blocksAnalysis).isNotEmpty) ...[
        const SizedBox(height: 12),
        SectionCard(
          title: l.analysisLimitations,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final limitation in report.limitations.where((l) => !l.blocksAnalysis))
                _bullet(text.limitation(limitation), AppColors.textDim),
              if (!cubit.hasPoses)
                _bullet(l.analysisPoseSessionOnly, AppColors.textDim),
            ],
          ),
        ),
      ],
      const SizedBox(height: 12),
      AnalysisReviewSection(
        cubit: cubit,
        text: text,
        position: position,
        onSeek: onSeek,
        onSend: onSend,
      ),
    ],
  ];
}

Widget _summary(AppLocalizations l, AnalysisText text, AnalysisReport report) {
  final tempo = report.tempo;
  final knee = report.angle('knee.left') ?? report.angle('knee.right');
  final elbow = report.angle('elbow.left') ?? report.angle('elbow.right');
  final range = knee?.rangeOfMotion ?? elbow?.rangeOfMotion;
  return Row(
    children: [
      _tile(l.analysisReps, '${report.repetitionCount}'),
      const SizedBox(width: 8),
      _tile(
        l.analysisTempo,
        tempo.meanRepMs == 0 ? '—' : '${(tempo.meanRepMs / 1000).toStringAsFixed(1)}s',
      ),
      const SizedBox(width: 8),
      _tile(l.analysisRange, range == null ? '—' : '${range.round()}°'),
      const SizedBox(width: 8),
      _tile(l.analysisConfidence, '${(report.confidence * 100).round()}%'),
    ],
  );
}

Widget _tile(String label, String value) => Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScriptText(
              label,
              style: AppTypography.label
                  .copyWith(fontSize: 9.5, letterSpacing: 0.8, color: AppColors.textDim),
            ),
            const SizedBox(height: 4),
            ScriptText(value, style: AppTypography.title.copyWith(fontSize: 15)),
          ],
        ),
      ),
    );

Widget _bullet(String line, Color color) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6, right: 8),
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
          Expanded(
            child: ScriptText(line, style: AppTypography.bodyText.copyWith(fontSize: 12.5)),
          ),
        ],
      ),
    );
