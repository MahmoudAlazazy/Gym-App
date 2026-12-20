import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../form_checks/domain/form_check.dart';
import '../../domain/analysis_report.dart';
import '../../domain/coach_review.dart';
import '../../domain/exercise_spec.dart';
import '../analysis_cubit.dart';
import '../analysis_text.dart';
import '../widgets/analysis_timeline.dart';
import '../widgets/pose_overlay.dart';

/// The coach's workspace for one clip: watch it, analyse it, check what the
/// rules found, and send only what he approved.
///
/// The order of the page is the order of the work. The video stays at the top
/// because every finding points into it, and the send button sits under the
/// review because nothing leaves this screen that he has not decided on.
class AnalysisWorkspaceScreen extends StatefulWidget {
  const AnalysisWorkspaceScreen({
    super.key,
    required this.formCheck,
    required this.controller,
    required this.onSend,
  });

  final FormCheck formCheck;
  final AnalysisCubit controller;

  /// The existing clip reply: the reviewed text reaches the client through the
  /// same endpoint the answer always used, so there is no second way to message
  /// a client.
  final Future<bool> Function(String body) onSend;

  @override
  State<AnalysisWorkspaceScreen> createState() => _AnalysisWorkspaceScreenState();
}

class _AnalysisWorkspaceScreenState extends State<AnalysisWorkspaceScreen> {
  VideoPlayerController? _video;
  bool _videoReady = false;
  bool _videoFailed = false;
  bool _overlayOn = true;
  bool _fullscreen = false;
  double _speed = 1;
  Duration _position = Duration.zero;
  final TextEditingController _notes = TextEditingController();
  final TextEditingController _mark = TextEditingController();
  String? _sendingError;

  AnalysisCubit get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _notes.text = _controller.review.notes;
    _controller.load();
    _openVideo();
  }

  @override
  void dispose() {
    _notes.dispose();
    _mark.dispose();
    _video?.removeListener(_onTick);
    _video?.dispose();
    super.dispose();
  }

  void _onTick() {
    final video = _video;
    if (video == null || !mounted) return;
    final position = video.value.position;
    if (position == _position) return;
    setState(() => _position = position);
  }

  Future<void> _openVideo() async {
    final url = widget.formCheck.videoUrl;
    if (url == null || url.isEmpty) {
      setState(() => _videoFailed = true);
      return;
    }
    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    _video = controller;
    try {
      await controller.initialize();
      if (!mounted) return;
      controller.addListener(_onTick);
      setState(() => _videoReady = true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _videoFailed = true);
    }
  }

  Future<void> _seek(Duration position) async {
    final video = _video;
    if (video == null || !_videoReady) return;
    await video.seekTo(position);
    setState(() => _position = position);
  }

  void _togglePlay() {
    final video = _video;
    if (video == null) return;
    setState(() {
      if (video.value.isPlaying) {
        video.pause();
      } else {
        video.play();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AnalysisCubit, AnalysisState>(
      bloc: widget.controller,
      builder: (context, _) => _body(context),
    );
  }

  Widget _body(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = AnalysisText(arabic: Localizations.localeOf(context).languageCode == 'ar');
    final report = _controller.report;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            if (!_fullscreen)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 16, 0),
                child: Row(
                  children: [
                    const BackChevron(),
                    const SizedBox(width: 4),
                    UserAvatar(name: widget.formCheck.clientName, size: 34),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ScriptText(
                            widget.formCheck.clientName.isEmpty
                                ? l.clientNoName
                                : widget.formCheck.clientName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.title.copyWith(fontSize: 16),
                          ),
                          ScriptText(
                            l.analysisTitle,
                            style: AppTypography.caption
                                .copyWith(fontSize: 11, color: AppColors.textDim),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(_fullscreen ? 0 : 16, 12, _fullscreen ? 0 : 16, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _player(l),
                    if (!_fullscreen) ...[
                      const SizedBox(height: 10),
                      _playerControls(l),
                      const SizedBox(height: 16),
                      if (report == null) _analyseCard(l, text) else ..._reportBody(l, text, report),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _player(AppLocalizations l) {
    final video = _video;
    final aspect = (video != null && video.value.isInitialized && video.value.aspectRatio > 0)
        ? video.value.aspectRatio
        : 16 / 9;
    final frame = _overlayOn ? _controller.poseAt(_position.inMilliseconds) : null;

    return ClipRRect(
      borderRadius: BorderRadius.circular(_fullscreen ? 0 : 16),
      child: Container(
        color: AppColors.surface,
        child: AspectRatio(
          aspectRatio: aspect,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_videoReady && video != null)
                FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: video.value.size.width,
                    height: video.value.size.height,
                    child: VideoPlayer(video),
                  ),
                )
              else
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _videoFailed ? Icons.videocam_off_outlined : Icons.hourglass_empty_rounded,
                        color: AppColors.textDim,
                        size: 24,
                      ),
                      const SizedBox(height: 8),
                      ScriptText(
                        _videoFailed ? l.formCheckVideoFailed : l.formCheckLoadingClip,
                        style: AppTypography.caption.copyWith(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              if (_overlayOn) PoseOverlay(frame: frame),
              if (_fullscreen)
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => setState(() => _fullscreen = false),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(color: AppColors.scrimStrong, shape: BoxShape.circle),
                      child: const Icon(Icons.close_fullscreen_rounded, size: 18, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _playerControls(AppLocalizations l) {
    final video = _video;
    final playing = video?.value.isPlaying ?? false;
    final duration = video?.value.duration ?? Duration.zero;
    return Column(
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: _togglePlay,
              child: Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(color: AppColors.redGlow, shape: BoxShape.circle),
                child: Icon(
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Flexible, not fixed: on a narrow phone the chips to the right of it
            // take the width, and a fixed stamp pushed the row 43 pixels past the
            // edge.
            Flexible(
              child: ScriptText(
                '${_stamp(_position.inMilliseconds)} / ${_stamp(duration.inMilliseconds)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 6),
            _chip(
              label: l.analysisOverlay,
              active: _overlayOn,
              onTap: () => setState(() => _overlayOn = !_overlayOn),
            ),
            const SizedBox(width: 6),
            _chip(
              label: _speed == 1 ? '1x' : '0.5x',
              active: _speed != 1,
              onTap: () {
                final next = _speed == 1 ? 0.5 : 1.0;
                setState(() => _speed = next);
                _video?.setPlaybackSpeed(next);
              },
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () => setState(() => _fullscreen = true),
              child: const Icon(Icons.fullscreen_rounded, size: 20, color: AppColors.textSecondary),
            ),
          ],
        ),
        if (widget.formCheck.exercise != null && widget.formCheck.exercise!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          ScriptText(
            widget.formCheck.exercise!.trim(),
            style: AppTypography.sectionTitle.copyWith(fontSize: 17),
          ),
        ],
        if (widget.formCheck.note != null && widget.formCheck.note!.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          ScriptText(
            widget.formCheck.note!.trim(),
            style: AppTypography.bodyText
                .copyWith(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }

  Widget _chip({required String label, required bool active, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppColors.redGlow : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(20),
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
  }

  Widget _analyseCard(AppLocalizations l, AnalysisText text) {
    final exercise = _controller.exercise;
    final running = _controller.running;
    final progress = _controller.progress;
    final report = _controller.report;

    return SectionCard(
      title: l.analysisFindings,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScriptText(
            exercise == null ? l.analysisChooseExerciseBody : l.analysisReadyBody,
            style: AppTypography.bodyText.copyWith(fontSize: 13, color: AppColors.textSecondary),
          ),
          if (exercise == null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final spec in ExerciseSpec.catalog)
                  _chip(
                    label: text.exerciseLabel(spec),
                    active: _controller.exercise?.id == spec.id,
                    onTap: () => _controller.chooseExercise(spec),
                  ),
              ],
            ),
          ],
          if (running) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress.fraction <= 0 ? null : progress.fraction,
                      minHeight: 6,
                      backgroundColor: AppColors.surfaceAlt,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.red),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ScriptText(
                  '${progress.percent}%',
                  style: AppTypography.caption.copyWith(fontSize: 11.5),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ScriptText(
              text.stage(progress.stage),
              style: AppTypography.caption.copyWith(fontSize: 11.5, color: AppColors.textDim),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _controller.cancel,
              child: ScriptText(
                l.analysisCancel,
                style: AppTypography.label.copyWith(fontSize: 12.5, color: AppColors.red),
              ),
            ),
          ] else ...[
            const SizedBox(height: 14),
            PrimaryButton(
              label: report == null ? l.analysisAnalyze : l.analysisRetry,
              onPressed: _controller.canAnalyse ? () => _controller.analyse() : null,
            ),
          ],
          if (_controller.hasFailed && !running) ...[
            const SizedBox(height: 8),
            ScriptText(
              l.analysisFailedToStart,
              style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.red),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _reportBody(AppLocalizations l, AnalysisText text, AnalysisReport report) {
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
                onPressed: _controller.canAnalyse ? () => _controller.analyse() : null,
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
            position: _position,
            duration: _video?.value.duration ?? report.clipDuration,
            onSeek: _seek,
            onIssueTap: (issue) => _seek(Duration(milliseconds: issue.timestampMs)),
            stampLabel: text.stamp,
          ),
        ),
        const SizedBox(height: 12),
        _findings(l, text, report),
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
                if (!_controller.hasPoses)
                  _bullet(l.analysisPoseSessionOnly, AppColors.textDim),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        _review(l, text, report),
      ],
    ];
  }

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

  Widget _findings(AppLocalizations l, AnalysisText text, AnalysisReport report) {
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
                for (final issue in issues) _findingTile(l, text, issue),
              ],
            ),
    );
  }

  Widget _findingTile(AppLocalizations l, AnalysisText text, FormIssue issue) {
    final decision = _controller.review.decisionFor(issue.code);
    final edited = _controller.review.findings[issue.code]?.editedText;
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
                onTap: () => _seek(Duration(milliseconds: issue.timestampMs)),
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
                () => _controller.decide(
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
                () => _controller.decide(
                  issue.code,
                  decision == FindingDecision.rejected
                      ? FindingDecision.pending
                      : FindingDecision.rejected,
                ),
              ),
              const SizedBox(width: 6),
              _smallAction(l.analysisEdit, false, () => _editIssue(text, issue)),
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

  Future<void> _editIssue(AnalysisText text, FormIssue issue) async {
    final existing = _controller.review.findings[issue.code]?.editedText;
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
    _controller.editFinding(issue.code, result);
  }

  Widget _review(AppLocalizations l, AnalysisText text, AnalysisReport report) {
    final marks = _controller.review.marks;
    final canSend = (_controller.hasAccepted || _notes.text.trim().isNotEmpty || marks.isNotEmpty) &&
        !_controller.busy;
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
                final position = _position;
                final note = _mark.text.trim();
                if (note.isEmpty) {
                  // The field is the sentence for the moment; with nothing
                  // written there is nothing to mark.
                  return;
                }
                _controller.addMark(position.inMilliseconds, note);
                _mark.clear();
                setState(() {});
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
                    onTap: () => _seek(Duration(milliseconds: mark.timestampMs)),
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
                    onTap: () => _controller.removeMark(mark.timestampMs),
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
            onChanged: (value) {
              _controller.setNotes(value);
              setState(() {});
            },
            style: AppTypography.bodyText.copyWith(fontSize: 13),
            decoration: InputDecoration(
              hintText: l.analysisNotesHint,
              counterText: '',
              contentPadding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            ),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: _controller.busy
                ? l.analysisSending
                : (_controller.review.hasApproved ? l.analysisSendAgain : l.analysisSend),
            onPressed: canSend ? () => _send(text, report) : null,
          ),
          if (_controller.sent) ...[
            const SizedBox(height: 8),
            ScriptText(
              l.analysisSent,
              style: AppTypography.caption
                  .copyWith(fontSize: 12, color: AppColors.greenBright),
            ),
          ],
          if (_sendingError != null) ...[
            const SizedBox(height: 8),
            ScriptText(
              _sendingError!,
              style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.red),
            ),
          ],
          if (_controller.notStored) ...[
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

  Future<void> _send(AnalysisText text, AnalysisReport report) async {
    final message = _controller.buildMessage(text);
    final l = AppLocalizations.of(context);
    if (message == null) {
      setState(() => _sendingError = l.analysisNeedDecision);
      return;
    }
    setState(() => _sendingError = null);
    final ok = await _controller.send(message, deliver: widget.onSend);
    if (!mounted) return;
    if (!ok) {
      setState(() => _sendingError = l.analysisSendFailed);
    }
  }

  String _stamp(int ms) {
    final total = (ms / 1000).floor();
    return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
  }
}
