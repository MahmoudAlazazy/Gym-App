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
import '../../domain/exercise_spec.dart';
import '../analysis_cubit.dart';
import '../analysis_text.dart';
import '../widgets/analysis_findings.dart';
import '../widgets/analysis_review_section.dart';
import '../widgets/analysis_timeline.dart';
import '../widgets/pose_overlay.dart';
import '../../../../core/observability/app_log.dart';

part 'analysis_workspace_screen_sections.dart';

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
    } catch (error, stack) {
      AppLog.warn('analysis_workspace_screen', error, stack);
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

  String _stamp(int ms) {
    final total = (ms / 1000).floor();
    return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
  }
}
