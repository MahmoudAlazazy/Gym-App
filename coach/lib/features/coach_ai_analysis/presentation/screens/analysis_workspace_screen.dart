import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
import '../../domain/exercise_spec.dart';
import '../analysis_cubit.dart';
import '../player_chrome_cubit.dart';
import '../widgets/analysis_report_body.dart';
import '../analysis_text.dart';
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
  final PlayerChromeCubit _chrome = PlayerChromeCubit();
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
    _chrome.close();
    super.dispose();
  }

  void _onTick() {
    final video = _video;
    if (video == null || !mounted) return;
    _chrome.tick(video.value.position);
  }

  Future<void> _openVideo() async {
    final url = widget.formCheck.videoUrl;
    if (url == null || url.isEmpty) {
      _chrome.videoFailed();
      return;
    }
    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    _video = controller;
    try {
      await controller.initialize();
      if (!mounted) return;
      controller.addListener(_onTick);
      _chrome.videoReady();
    } catch (error, stack) {
      AppLog.warn('analysis_workspace_screen', error, stack);
      if (!mounted) return;
      _chrome.videoFailed();
    }
  }

  Future<void> _seek(Duration position) async {
    final video = _video;
    if (video == null || !_chrome.state.ready) return;
    await video.seekTo(position);
    _chrome.seeked(position);
  }

  void _togglePlay() {
    final video = _video;
    if (video == null) return;
    if (video.value.isPlaying) {
      video.pause();
      _chrome.setPlaying(false);
    } else {
      video.play();
      _chrome.setPlaying(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AnalysisCubit, AnalysisState>(
      bloc: widget.controller,
      builder: (context, _) => BlocBuilder<PlayerChromeCubit, PlayerChromeState>(
        bloc: _chrome,
        builder: (context, chrome) => _body(context, chrome),
      ),
    );
  }

  Widget _body(BuildContext context, PlayerChromeState chrome) {
    final l = AppLocalizations.of(context);
    final text = AnalysisText(arabic: Localizations.localeOf(context).languageCode == 'ar');
    final report = _controller.report;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            if (!chrome.fullscreen)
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
                padding: EdgeInsets.fromLTRB(
                    chrome.fullscreen ? 0 : 16, 12, chrome.fullscreen ? 0 : 16, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _player(l, chrome),
                    if (!chrome.fullscreen) ...[
                      const SizedBox(height: 10),
                      _playerControls(l, chrome),
                      const SizedBox(height: 16),
                      if (report == null) _analyseCard(l, text) else ...analysisReportBody(
                          context, text, report, _controller, _seek,
                          position: chrome.position,
                          duration: _video?.value.duration,
                          onSend: widget.onSend,
                        ),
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

  Widget _player(AppLocalizations l, PlayerChromeState chrome) {
    final video = _video;
    final aspect = (video != null && video.value.isInitialized && video.value.aspectRatio > 0)
        ? video.value.aspectRatio
        : 16 / 9;
    final frame = chrome.overlayOn ? _controller.poseAt(chrome.position.inMilliseconds) : null;

    return ClipRRect(
      borderRadius: BorderRadius.circular(chrome.fullscreen ? 0 : 16),
      child: Container(
        color: AppColors.surface,
        child: AspectRatio(
          aspectRatio: aspect,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (chrome.ready && video != null)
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
                        chrome.failed
                            ? Icons.videocam_off_outlined
                            : Icons.hourglass_empty_rounded,
                        color: AppColors.textDim,
                        size: 24,
                      ),
                      const SizedBox(height: 8),
                      ScriptText(
                        chrome.failed ? l.formCheckVideoFailed : l.formCheckLoadingClip,
                        style: AppTypography.caption.copyWith(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              if (chrome.overlayOn) PoseOverlay(frame: frame),
              if (chrome.fullscreen)
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: _chrome.exitFullscreen,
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




  String _stamp(int ms) {
    final total = (ms / 1000).floor();
    return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
  }
}
