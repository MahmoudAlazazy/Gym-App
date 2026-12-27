import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../domain/analysis_report.dart';

/// The clip as a strip: where the reps were, where the issues are, and where
/// the playhead is.
///
/// It is the map between the report and the video. A finding says "at 0:12";
/// this is the thing that shows where 0:12 is and takes a tap to get there.
class AnalysisTimeline extends StatelessWidget {
  const AnalysisTimeline({
    super.key,
    required this.report,
    required this.position,
    required this.duration,
    required this.onSeek,
    required this.onIssueTap,
    required this.stampLabel,
  });

  final AnalysisReport report;
  final Duration position;
  final Duration duration;
  final void Function(Duration position) onSeek;
  final void Function(FormIssue issue) onIssueTap;

  /// mm:ss for a chip, in the reader's language.
  final String Function(int timestampMs) stampLabel;

  @override
  Widget build(BuildContext context) {
    final total = duration.inMilliseconds <= 0 ? 1 : duration.inMilliseconds;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 34,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) {
                  final ms = (details.localPosition.dx / width).clamp(0.0, 1.0) * total;
                  onSeek(Duration(milliseconds: ms.round()));
                },
                child: CustomPaint(
                  painter: _TimelinePainter(
                    report: report,
                    positionMs: position.inMilliseconds,
                    totalMs: total,
                  ),
                  size: Size(width, 34),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final issue in report.orderedIssues.take(4))
                  _IssueChip(
                    label: stampLabel(issue.timestampMs),
                    onTap: () => onIssueTap(issue),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _IssueChip extends StatelessWidget {
  const _IssueChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.redGlow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.red.withValues(alpha: 0.5)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 11,
            fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _TimelinePainter extends CustomPainter {
  _TimelinePainter({
    required this.report,
    required this.positionMs,
    required this.totalMs,
  });

  final AnalysisReport report;
  final int positionMs;
  final int totalMs;

  @override
  void paint(Canvas canvas, Size size) {
    final track = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 12, size.width, 10),
      const Radius.circular(5),
    );
    canvas.drawRRect(track, Paint()..color = AppColors.surfaceAlt);

    double xOf(int ms) => (ms / totalMs).clamp(0.0, 1.0) * size.width;

    // The halves of each rep, so the set's rhythm is visible at a glance.
    final eccentric = Paint()..color = AppColors.red.withValues(alpha: 0.55);
    final concentric = Paint()..color = AppColors.red.withValues(alpha: 0.28);
    for (final phase in report.phases) {
      if (phase.endMs <= phase.startMs) continue;
      final left = xOf(phase.startMs);
      final right = xOf(phase.endMs);
      canvas.drawRect(
        Rect.fromLTRB(left, 12, right, 22),
        phase.kind == PhaseKind.eccentric ? eccentric : concentric,
      );
    }

    // A tick at every rep's turn: the moment the body was at the far end.
    final tick = Paint()
      ..color = AppColors.textPrimary
      ..strokeWidth = 1.4;
    for (final rep in report.repetitions) {
      final x = xOf(rep.turnMs);
      canvas.drawLine(Offset(x, 7), Offset(x, 27), tick);
    }

    // Issues as dots above the track, at their own timestamps.
    final issueDot = Paint()..color = AppColors.red;
    for (final issue in report.issues) {
      canvas.drawCircle(Offset(xOf(issue.timestampMs), 5), 3, issueDot);
    }

    // The playhead.
    final playhead = xOf(positionMs);
    canvas.drawLine(
      Offset(playhead, 2),
      Offset(playhead, 30),
      Paint()
        ..color = AppColors.textPrimary
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_TimelinePainter oldDelegate) =>
      oldDelegate.positionMs != positionMs ||
      oldDelegate.report != report ||
      oldDelegate.totalMs != totalMs;
}
