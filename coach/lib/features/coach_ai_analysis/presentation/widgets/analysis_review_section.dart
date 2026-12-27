import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../analysis_cubit.dart';
import '../analysis_review_cubit.dart';
import '../analysis_text.dart';

/// What the coach will send: a sentence for a moment, his own notes, and the
/// decision he already took on each finding.
///
/// It owns the two fields he types into and the sentence a failed send says, so
/// the screen above it holds the clip and the video and nothing else.
class AnalysisReviewSection extends StatefulWidget {
  const AnalysisReviewSection({
    super.key,
    required this.cubit,
    required this.text,
    required this.position,
    required this.onSeek,
    required this.onSend,
  });

  final AnalysisCubit cubit;
  final AnalysisText text;

  /// Where the player is, so a mark is written at the moment he is looking at.
  final Duration position;

  final void Function(Duration position) onSeek;

  /// The clip's own reply endpoint: there is no second way to message a client.
  final Future<bool> Function(String body) onSend;

  @override
  State<AnalysisReviewSection> createState() => _AnalysisReviewSectionState();
}

class _AnalysisReviewSectionState extends State<AnalysisReviewSection> {
  final TextEditingController _notes = TextEditingController();
  final TextEditingController _mark = TextEditingController();
  final AnalysisReviewCubit _review = AnalysisReviewCubit();

  AnalysisCubit get cubit => widget.cubit;
  AnalysisText get text => widget.text;
  Duration get position => widget.position;
  Future<bool> Function(String body) get onSend => widget.onSend;
  void Function(Duration position) get onSeek => widget.onSeek;

  @override
  void initState() {
    super.initState();
    _notes.text = cubit.review.notes;
  }

  @override
  void dispose() {
    _notes.dispose();
    _mark.dispose();
    _review.close();
    super.dispose();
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

  @override
  Widget build(BuildContext context) => BlocBuilder<AnalysisCubit, AnalysisState>(
        bloc: cubit,
        builder: (context, _) => BlocBuilder<AnalysisReviewCubit, AnalysisReviewState>(
          bloc: _review,
          builder: (context, state) =>
              _card(AppLocalizations.of(context), text, state),
        ),
      );

  Widget _card(AppLocalizations l, AnalysisText text, AnalysisReviewState state) {
    final marks = cubit.review.marks;
    final canSend = (cubit.hasAccepted || _notes.text.trim().isNotEmpty || marks.isNotEmpty) &&
        !cubit.busy;
    return SectionCard(
      title: l.analysisYourReview,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ScriptText(
                  l.analysisMarkHint,
                  style: AppTypography.caption.copyWith(fontSize: 11, color: AppColors.textDim),
                ),
              ),
              const SizedBox(width: 8),
              _smallAction(l.analysisMarkMoment, false, () async {
                final at = position;
                final note = _mark.text.trim();
                if (note.isEmpty) {
                  // The field is the sentence for the moment; with nothing
                  // written there is nothing to mark.
                  return;
                }
                cubit.addMark(at.inMilliseconds, note);
                _mark.clear();
              }),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _mark,
            maxLength: 300,
            style: AppTypography.bodyText.copyWith(fontSize: 13),
            decoration: InputDecoration(
              hintText: l.analysisMarkPlaceholder,
              counterText: '',
              contentPadding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            ),
          ),
          for (final mark in marks)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => onSeek(Duration(milliseconds: mark.timestampMs)),
                    child: ScriptText(
                      text.stamp(mark.timestampMs),
                      style: AppTypography.caption
                          .copyWith(fontSize: 11, color: AppColors.red),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ScriptText(
                      mark.note,
                      style: AppTypography.bodyText.copyWith(fontSize: 12.5),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => cubit.removeMark(mark.timestampMs),
                    child: const Icon(Icons.close_rounded, size: 15, color: AppColors.textDim),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          ScriptText(
            l.analysisNotesLabel,
            style: AppTypography.label
                .copyWith(fontSize: 10.5, letterSpacing: 1.1, color: AppColors.textMuted),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _notes,
            minLines: 3,
            maxLines: 6,
            maxLength: 2000,
            onChanged: cubit.setNotes,
            style: AppTypography.bodyText.copyWith(fontSize: 13),
            decoration: InputDecoration(
              hintText: l.analysisNotesHint,
              counterText: '',
              contentPadding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            ),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: cubit.busy
                ? l.analysisSending
                : (cubit.review.hasApproved ? l.analysisSendAgain : l.analysisSend),
            onPressed: canSend ? () => _send(text) : null,
          ),
          if (cubit.sent) ...[
            const SizedBox(height: 8),
            ScriptText(
              l.analysisSent,
              style: AppTypography.caption
                  .copyWith(fontSize: 12, color: AppColors.greenBright),
            ),
          ],
          if (state.sendingError != null) ...[
            const SizedBox(height: 8),
            ScriptText(
              state.sendingError!,
              style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.red),
            ),
          ],
          if (cubit.notStored) ...[
            const SizedBox(height: 8),
            ScriptText(
              l.analysisNotStored,
              style: AppTypography.caption.copyWith(fontSize: 11.5, color: AppColors.textDim),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _send(AnalysisText text) async {
    final message = cubit.buildMessage(text);
    final l = AppLocalizations.of(context);
    if (message == null) {
      _review.failed(l.analysisNeedDecision);
      return;
    }
    _review.clearError();
    final ok = await cubit.send(message, deliver: onSend);
    if (!mounted) return;
    if (!ok) _review.failed(l.analysisSendFailed);
  }
}
