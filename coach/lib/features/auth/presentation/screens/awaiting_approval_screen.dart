import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/coach_application_state.dart';
import '../session_controller.dart';

/// Shown when the account signed in but is not a coach yet: his application is
/// waiting, was never sent, or was turned down.
///
/// The app says which one, using the status on his own application row, and it
/// opens nothing behind this screen. A coach who has just been approved gets in
/// through the button that re-reads the account.
class AwaitingApprovalScreen extends StatelessWidget {
  const AwaitingApprovalScreen({super.key, required this.session});

  final SessionController session;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final application = session.application;
    final rejected = application?.status == CoachApplicationStatus.rejected;
    final note = application?.reviewNote?.trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full bleed, held to the right of the frame so the rack and the red
          // light stay in shot at any screen height.
          Image.asset('assets/images/auth_bg.jpg',
              fit: BoxFit.cover, alignment: Alignment.centerRight),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xB3050505), Color(0xCC050505), Color(0xE6050505)],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: const BoxDecoration(
                        color: Color(0xFF170A0B),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        rejected
                            ? Icons.block_rounded
                            : Icons.hourglass_top_rounded,
                        size: 32,
                        color: AppColors.red,
                      ),
                    ),
                    const SizedBox(height: 22),
                    ScriptText(
                      rejected ? l.applicationRejectedTitle : l.pendingApproval,
                      textAlign: TextAlign.center,
                      style: AppTypography.title
                          .copyWith(fontSize: 19, height: 1.4),
                    ),
                    const SizedBox(height: 10),
                    if (rejected)
                      ScriptText(l.applicationRejectedBody,
                          textAlign: TextAlign.center,
                          style: AppTypography.subtitle.copyWith(
                              fontSize: 13.5,
                              height: 1.55,
                              color: AppColors.textSecondary))
                    else
                      ScriptText(l.pendingApprovalBody,
                          textAlign: TextAlign.center,
                          style: AppTypography.subtitle.copyWith(
                              fontSize: 13.5,
                              height: 1.55,
                              color: AppColors.textSecondary)),
                    if (rejected && note != null && note.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _AdminNote(l: l, note: note),
                    ],
                    const SizedBox(height: 18),
                    if (application != null)
                      _StatusLine(l: l, application: application),
                    const SizedBox(height: 26),
                    // "Check again" only helps a coach who is waiting: a
                    // rejected application stays rejected, so that state gets
                    // the way forward instead of a button that reads the same
                    // row again.
                    if (!rejected)
                      PrimaryButton(
                        label: l.checkAgain,
                        expanded: false,
                        onPressed: session.busy ? null : () => session.refresh(),
                      )
                    else
                      ScriptText(l.reapplyLine,
                          textAlign: TextAlign.center,
                          style: AppTypography.caption.copyWith(
                              fontSize: 12.5,
                              height: 1.6,
                              color: AppColors.textDim)),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: session.busy ? null : () => session.signOut(),
                      child: ScriptText(l.backToSignIn,
                          style: AppTypography.caption
                              .copyWith(fontSize: 12.5, color: AppColors.textSecondary)),
                    ),
                  ],
                ),
              ),
            ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The reviewer's words, marked as his: a label, a quote mark and a block that
/// is not our paragraph style, so it cannot be read as our own copy.
class _AdminNote extends StatelessWidget {
  const _AdminNote({required this.l, required this.note});

  final AppLocalizations l;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: const Color(0x66050505),
        borderRadius: BorderRadius.circular(12),
        // The quote rule sits on the leading edge, whichever way the screen runs.
        border: Border(
          left: Directionality.of(context) == TextDirection.rtl
              ? BorderSide.none
              : const BorderSide(color: AppColors.red, width: 2),
          right: Directionality.of(context) == TextDirection.rtl
              ? const BorderSide(color: AppColors.red, width: 2)
              : BorderSide.none,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScriptText(l.reviewNoteLabel,
              style: AppTypography.caption.copyWith(
                  fontSize: 10.5,
                  letterSpacing: 0.4,
                  color: AppColors.textDim)),
          const SizedBox(height: 6),
          ScriptText('"$note"',
              style: AppTypography.subtitle.copyWith(
                  fontSize: 13, height: 1.5, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

/// The real status, straight off his application row: never a made-up number.
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.l, required this.application});

  final AppLocalizations l;
  final CoachApplicationState application;

  @override
  Widget build(BuildContext context) {
    final status = switch (application.status) {
      CoachApplicationStatus.draft => l.statusDraft,
      CoachApplicationStatus.pending => l.statusPending,
      CoachApplicationStatus.approved => l.statusApproved,
      CoachApplicationStatus.rejected => l.statusRejected,
    };
    final submitted = application.submittedAt;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        _pill(status, strong: true),
        if (submitted != null)
          _pill('${l.submittedOn} ${DateLabels.short(l, submitted.toLocal())}'),
      ],
    );
  }

  Widget _pill(String text, {bool strong = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xCC050505),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: strong ? const Color(0x55E6171F) : AppColors.hairlineStrong),
      ),
      child: ScriptText(text,
          style: AppTypography.caption.copyWith(
              fontSize: 11,
              color: strong ? AppColors.red : AppColors.textSecondary)),
    );
  }
}
