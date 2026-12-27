import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/analysis_report.dart';
import '../../domain/coach_review.dart';
import '../analysis_cubit.dart';
import '../analysis_text.dart';

/// What the rules found on this clip, and the three decisions the coach takes on
/// each finding.
///
/// It was the middle of a 900-line screen. The widget tree is the one that was
/// there before; the seek it triggers stays the screen's own, handed in as a
/// callback.
class AnalysisFindings extends StatelessWidget {
  const AnalysisFindings({
    super.key,
    required this.cubit,
    required this.text,
    required this.report,
    required this.onSeek,
  });

  final AnalysisCubit cubit;
  final AnalysisText text;
  final AnalysisReport report;
  final void Function(Duration position) onSeek;

  @override
  Widget build(BuildContext context) => _findings(context, AppLocalizations.of(context), text);

  Widget _findings(BuildContext context, AppLocalizations l, AnalysisText text) {
    final issues = report.orderedIssues;
    return SectionCard(
      title: l.analysisFindings,
      child: issues.isEmpty
          ? ScriptText(
              l.analysisNoFindings,
              style: AppTypography.bodyText.copyWith(fontSize: 13, color: AppColors.textSecondary),
            )
          : Column(
              children: [
                for (final issue in issues) _findingTile(context, l, text, issue),
              ],
            ),
    );
  }

  Widget _findingTile(BuildContext context, AppLocalizations l, AnalysisText text, FormIssue issue) {
    final decision = cubit.review.decisionFor(issue.code);
    final edited = cubit.review.findings[issue.code]?.editedText;
    final color = switch (issue.severity) {
      IssueSeverity.major => AppColors.red,
      IssueSeverity.moderate => AppColors.gold,
      IssueSeverity.note => AppColors.textDim,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceInset,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: decision == FindingDecision.accepted
              ? AppColors.red.withValues(alpha: 0.45)
              : AppColors.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ScriptText(
                  text.issueTitle(issue.code),
                  style: AppTypography.label.copyWith(fontSize: 13.5),
                ),
              ),
              GestureDetector(
                onTap: () => onSeek(Duration(milliseconds: issue.timestampMs)),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.redGlow,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    text.stamp(issue.timestampMs),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 10.5,
                      fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ScriptText(
            edited ?? text.issueDetail(issue),
            style: AppTypography.bodyText
                .copyWith(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              // Flexible for the same reason as the stamp above: three actions
              // sit to the right of it, and on a narrow phone the line was pushed
              // past the edge.
              Flexible(
                child: ScriptText(
                  '${text.severity(issue.severity)} · ${l.analysisConfidence} ${(issue.confidence * 100).round()}%',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(fontSize: 10.5, color: AppColors.textDim),
                ),
              ),
              const SizedBox(width: 6),
              _smallAction(
                l.analysisAccept,
                decision == FindingDecision.accepted,
                () => cubit.decide(
                  issue.code,
                  decision == FindingDecision.accepted
                      ? FindingDecision.pending
                      : FindingDecision.accepted,
                ),
              ),
              const SizedBox(width: 6),
              _smallAction(
                l.analysisReject,
                decision == FindingDecision.rejected,
                () => cubit.decide(
                  issue.code,
                  decision == FindingDecision.rejected
                      ? FindingDecision.pending
                      : FindingDecision.rejected,
                ),
              ),
              const SizedBox(width: 6),
              _smallAction(l.analysisEdit, false, () => _editIssue(context, text, issue)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _smallAction(String label, bool active, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: active ? AppColors.redGlow : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: active ? AppColors.red : AppColors.hairline),
          ),
          child: ScriptText(
            label,
            style: AppTypography.caption.copyWith(
              fontSize: 11,
              color: active ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
      );

  Future<void> _editIssue(BuildContext context, AnalysisText text, FormIssue issue) async {
    final existing = cubit.review.findings[issue.code]?.editedText;
    final controller = TextEditingController(text: existing ?? '');
    final l = AppLocalizations.of(context);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(l.analysisEditTitle, style: AppTypography.title.copyWith(fontSize: 16)),
        content: TextField(
          controller: controller,
          minLines: 3,
          maxLines: 6,
          autofocus: true,
          style: AppTypography.bodyText.copyWith(fontSize: 13),
          decoration: InputDecoration(hintText: text.findingLine(issue)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l.cancel, style: AppTypography.label.copyWith(fontSize: 13)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(l.analysisSave, style: AppTypography.label.copyWith(fontSize: 13)),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    cubit.editFinding(issue.code, result);
  }
}
