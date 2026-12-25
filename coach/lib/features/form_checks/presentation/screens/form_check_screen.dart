import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:video_player/video_player.dart';

import '../../di/form_checks_module.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../coach_ai_analysis/data/analysis_pipeline.dart';
import '../../../coach_ai_analysis/data/pose_detector.dart';
import '../../../coach_ai_analysis/data/video_downloader.dart';
import '../../../coach_ai_analysis/data/video_frame_source.dart';
import '../../../coach_ai_analysis/domain/exercise_spec.dart';
import '../../../coach_ai_analysis/presentation/analysis_cubit.dart';
import '../../../coach_ai_analysis/presentation/screens/analysis_workspace_screen.dart';
import '../../domain/form_check.dart';
import '../form_check_player_cubit.dart';
import '../form_checks_cubit.dart';
import '../../../../core/observability/app_log.dart';

/// One clip: watch it, then answer it.
///
/// Opening it marks it watched, which is what the client sees on his own side,
/// and the answer goes back to him through the same API. The field stays open
/// on an answered clip so the coach can say one more thing.
class FormCheckScreen extends StatefulWidget {
  const FormCheckScreen({super.key, required this.formCheck, required this.controller});

  final FormCheck formCheck;
  final FormChecksCubit controller;

  @override
  State<FormCheckScreen> createState() => _FormCheckScreenState();
}

class _FormCheckScreenState extends State<FormCheckScreen> {
  final TextEditingController _reply = TextEditingController();
  VideoPlayerController? _video;
  late final FormCheckPlayerCubit _player =
      FormCheckPlayerCubit(draft: widget.formCheck.reply ?? '');

  @override
  void initState() {
    super.initState();
    widget.controller.watched(widget.formCheck.id);
    _reply.text = widget.formCheck.reply ?? '';
    _reply.addListener(_onTyped);
    _openVideo();
  }

  @override
  void dispose() {
    _reply.removeListener(_onTyped);
    _reply.dispose();
    _video?.dispose();
    _player.close();
    super.dispose();
  }

  void _onTyped() {
    widget.controller.clearSent();
    _player.draftChanged(_reply.text);
  }

  Future<void> _openVideo() async {
    final url = widget.formCheck.videoUrl;
    if (url == null || url.isEmpty) {
      _player.videoFailed();
      return;
    }
    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    _video = controller;
    try {
      await controller.initialize();
      if (!mounted) return;
      _player.videoReady();
      await controller.play();
    } catch (error, stack) {
      AppLog.warn('form_check_screen', error, stack);
      // A clip that cannot be played here is said plainly, not left as a black
      // box that looks like a loading screen forever.
      if (!mounted) return;
      _player.videoFailed();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FormChecksCubit, FormChecksState>(
      bloc: widget.controller,
      builder: (context, _) => BlocBuilder<FormCheckPlayerCubit, FormCheckPlayerState>(
        bloc: _player,
        builder: (context, player) => _body(context, player),
      ),
    );
  }

  Widget _body(BuildContext context, FormCheckPlayerState player) {
    final l = AppLocalizations.of(context);
    final controller = widget.controller;
    // The row is read again after an answer, so the screen shows the server's
    // version of the reply rather than what was typed.
    final check = controller.byId(widget.formCheck.id) ?? widget.formCheck;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const BackChevron(),
                  const SizedBox(width: 6),
                  UserAvatar(name: check.clientName, size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScriptText(
                          check.clientName.isEmpty ? l.clientNoName : check.clientName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.title.copyWith(fontSize: 17),
                        ),
                        if (check.createdAt != null)
                          ScriptText(DateLabels.short(l, check.createdAt!),
                              style: AppTypography.caption.copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                  if (check.isWatched)
                    ScriptText(l.formCheckWatched,
                        style: AppTypography.caption
                            .copyWith(fontSize: 10.5, color: AppColors.textDim)),
                ],
              ),
              const SizedBox(height: 14),
              _videoBox(l, player),
              if (check.exercise != null && check.exercise!.isNotEmpty) ...[
                const SizedBox(height: 14),
                ScriptText(check.exercise!,
                    style: AppTypography.sectionTitle.copyWith(fontSize: 18)),
              ],
              if (check.note != null && check.note!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ScriptText(l.formCheckNoteLabel,
                          style: AppTypography.label.copyWith(
                              fontSize: 10.5,
                              letterSpacing: 1.1,
                              color: AppColors.textMuted)),
                      const SizedBox(height: 6),
                      ScriptText(check.note!.trim(),
                          style: AppTypography.bodyText.copyWith(fontSize: 13.5)),
                    ],
                  ),
                ),
              ],
              if (analysisRepositoryOrNull() != null) ...[
                const SizedBox(height: 16),
                PrimaryButton(
                  label: l.formCheckAnalyze,
                  onPressed: () => _openAnalysis(check),
                ),
              ],
              const SizedBox(height: 18),
              ScriptText(l.formCheckReplyLabel,
                  style: AppTypography.label.copyWith(
                      fontSize: 10.5, letterSpacing: 1.1, color: AppColors.textMuted)),
              const SizedBox(height: 8),
              TextField(
                controller: _reply,
                minLines: 3,
                maxLines: 6,
                maxLength: 2000,
                textInputAction: TextInputAction.newline,
                style: AppTypography.bodyText.copyWith(fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: l.formCheckReplyHint,
                  counterText: '',
                  contentPadding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                ),
              ),
              if (check.isAnswered && check.repliedAt != null) ...[
                const SizedBox(height: 6),
                ScriptText(l.formCheckAnsweredOn(DateLabels.short(l, check.repliedAt!)),
                    style: AppTypography.caption
                        .copyWith(fontSize: 11, color: AppColors.textDim)),
              ],
              const SizedBox(height: 14),
              PrimaryButton(
                label: controller.state.busy
                    ? l.formCheckSending
                    : (check.isAnswered ? l.formCheckSendAgain : l.formCheckSend),
                onPressed: _canSend(controller, check, player) ? () => _send(check) : null,
              ),
              if (_status(l, controller) != null) ...[
                const SizedBox(height: 10),
                _status(l, controller)!,
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool _canSend(
    FormChecksCubit controller,
    FormCheck check,
    FormCheckPlayerState player,
  ) {
    if (controller.state.busy) return false;
    final text = player.draft.trim();
    if (text.isEmpty) return false;
    // Nothing changed since the last answer is not something to send again.
    return text != (check.reply ?? '').trim();
  }

  /// Opens the analysis workspace on this clip.
  ///
  /// The analysis is built here rather than in the scope because the pipeline is
  /// device machinery with no configuration: a decoder, the pose model, and the
  /// clip's own downloader. The stored reports come from the scope, so a build
  /// with no server does not offer a button that cannot save.
  Future<void> _openAnalysis(FormCheck check) async {
    final repository = analysisRepositoryOrNull();
    if (repository == null) return;
    final controller = AnalysisCubit(
      formCheckId: check.id,
      videoUrl: check.videoUrl ?? '',
      pipeline: AnalysisPipeline(
        frames: DeviceVideoFrameSource(),
        detector: MediaPipePoseDetector(),
        downloader: DeviceVideoDownloader(),
      ),
      repository: repository,
      exercise: ExerciseSpec.match(check.exercise),
      arabic: Localizations.localeOf(context).languageCode == 'ar',
    );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AnalysisWorkspaceScreen(
          formCheck: check,
          controller: controller,
          onSend: (body) => widget.controller.answer(id: check.id, body: body),
        ),
      ),
    );
    unawaited(controller.close());
  }

  Future<void> _send(FormCheck check) async {
    FocusScope.of(context).unfocus();
    await widget.controller.answer(id: check.id, body: _reply.text);
  }

  Widget? _status(AppLocalizations l, FormChecksCubit controller) {
    if (controller.state.busy) return null;
    if (controller.state.sent) {
      return ScriptText(l.formCheckSent,
          style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.greenBright));
    }
    if (controller.state.failed) {
      return ScriptText(l.formCheckFailed,
          style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.red));
    }
    return null;
  }

  Widget _videoBox(AppLocalizations l, FormCheckPlayerState player) {
    final video = _video;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        height: 210,
        color: AppColors.surface,
        child: player.ready && video != null
            ? GestureDetector(
                onTap: () {
                  if (video.value.isPlaying) {
                    video.pause();
                    _player.setPlaying(false);
                  } else {
                    video.play();
                    _player.setPlaying(true);
                  }
                },
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AspectRatio(
                      aspectRatio: video.value.aspectRatio == 0 ? 16 / 9 : video.value.aspectRatio,
                      child: VideoPlayer(video),
                    ),
                    if (!video.value.isPlaying)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: const BoxDecoration(
                          color: AppColors.redGlow,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.play_arrow_rounded, size: 26, color: Colors.white),
                      ),
                  ],
                ),
              )
            : Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      player.failed
                          ? Icons.videocam_off_outlined
                          : Icons.hourglass_empty_rounded,
                      size: 26,
                      color: AppColors.textDim,
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: ScriptText(
                        player.failed ? l.formCheckVideoFailed : l.formCheckLoadingClip,
                        textAlign: TextAlign.center,
                        style: AppTypography.caption.copyWith(fontSize: 11.5),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
