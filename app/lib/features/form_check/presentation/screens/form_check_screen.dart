import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/services/document_picker.dart';
import '../../../../core/services/video_picker.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../domain/repositories/form_check_repository.dart';
import 'dart:async';

import '../../analysis/presentation/form_check_analysis_cubit.dart';
import '../../analysis/presentation/form_check_analysis_text.dart';
import '../../analysis/presentation/widgets/form_check_report.dart';
import '../form_check_send_cubit.dart';
import '../form_check_preview_controller.dart';
import '../widgets/form_check_corners.dart';

/// Reference: "FORM CHECK" - his frame with the corner brackets, the timer badge
/// and the lifter.
///
/// What it does: the client films a set or picks a clip he already filmed, names
/// the exercise, adds a note, and sends it to his coach, who checks the form and
/// replies in chat. What it does not do: check the form by itself, and it never
/// says a clip was sent when the row was not written.
class FormCheckScreen extends StatefulWidget {
  const FormCheckScreen({
    super.key,
    this.controller,
    this.analysis,
    this.picker = const VideoPicker(),
    this.exerciseName = '',
  });

  /// Null means this build has no backend: the screen says so and sends nothing.
  final FormCheckSendCubit? controller;

  /// The on-device analysis, for a client with no coach. Null builds one; a
  /// build without the pipeline says so rather than pretending to a report.
  final FormCheckAnalysisCubit? analysis;

  final VideoPicker picker;

  final String exerciseName;

  @override
  State<FormCheckScreen> createState() => _FormCheckScreenState();
}

class _FormCheckScreenState extends State<FormCheckScreen> {
  StreamSubscription<FormCheckSendState>? _subscription;
  StreamSubscription<FormCheckAnalysisState>? _analysisSubscription;
  late final FormCheckAnalysisCubit _analysis =
      widget.analysis ?? FormCheckAnalysisCubit();
  late final FormCheckSendCubit _controller =
      widget.controller ?? FormCheckSendCubit();
  late final TextEditingController _exercise =
      TextEditingController(text: widget.exerciseName);
  final TextEditingController _note = TextEditingController();

  /// The clip in the frame and the line under it.
  final _preview = FormCheckPreviewController();

  @override
  void initState() {
    super.initState();
    if (widget.exerciseName.isNotEmpty)
      _controller.setExerciseName(widget.exerciseName);
    _subscription = _controller.stream.listen((_) => _rebuild());
    _analysisSubscription = _analysis.stream.listen((_) => _rebuild());
    // Which flow this client gets. A failure leaves it unknown, and unknown
    // keeps the flow he has always had.
    _controller.loadCoachPresence();
  }

  @override
  void dispose() {
    _preview.dispose();
    _revision.dispose();
    _subscription?.cancel();
    _analysisSubscription?.cancel();
    if (widget.controller == null) _controller.close();
    if (widget.analysis == null) _analysis.close();
    _exercise.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Bumped when the cubit's state changes, so the page redraws without
  /// setState.
  final _revision = ValueNotifier<int>(0);

  void _rebuild() {
    if (mounted) _revision.value = _revision.value + 1;
  }

  Future<void> _pick({required bool camera}) async {
    _preview.clear();
    try {
      final picked =
          camera ? await widget.picker.record() : await widget.picker.browse();
      if (!mounted || picked == null) return; // cancelled
      if (picked.document.bytes.length > DocumentPicker.maxVideoBytes) {
        _preview.say(AppLocalizations.of(context).formCheckTooBig,
            isError: true);
        return;
      }
      _controller.chooseClip(picked.document,
          durationSeconds: picked.durationSeconds);
      await _preview.playClip(
          picked.document, AppLocalizations.of(context).formCheckPreviewFailed);
    } on AppPickerException catch (e) {
      if (!mounted) return;
      _preview.say(
        switch (e.code) {
          VideoPicker.cameraDenied =>
            AppLocalizations.of(context).formCheckCameraDenied,
          VideoPicker.tooBig => AppLocalizations.of(context).formCheckTooBig,
          _ => e.code,
        },
        isError: true,
      );
    }
  }

  void _togglePlayback() => _preview.togglePlayback();

  /// True once the server has said this client has no coach.
  bool get _noCoach => _controller.hasCoach == false;

  FormCheckAnalysisText get _analysisText => FormCheckAnalysisText(
      arabic: Localizations.localeOf(context).languageCode == 'ar');

  /// Runs the check on the phone, for a client with nobody to send a clip to.
  Future<void> _analyse() async {
    _preview.clear();
    final clip = _controller.state.clip;
    if (clip == null) {
      _preview.say(AppLocalizations.of(context).formCheckAnalysisNeedsClip, isError: true);
      return;
    }
    await _analysis.run(
      bytes: clip.bytes,
      extension: clip.extension,
      exerciseName: _controller.state.exerciseName.trim(),
    );
  }

  Future<void> _send() async {
    _preview.clear();
    try {
      final ok = await _controller.send();
      if (!mounted) return;
      if (ok) {
        _preview.say(null, isError: false);
      } else {
        _preview.say(_explain(_controller.failure), isError: true);
      }
    } on AppException catch (e) {
      if (!mounted) return;
      _preview.say(_explain(e), isError: true);
    }
  }

  /// Turns a failure into something the client can act on. The three codes that
  /// have an action behind them get their own line; anything else shows what the
  /// server said, because inventing a friendlier reason would hide the truth.
  /// "12.4 MB", so the wait has a reason on screen.
  String _sizeLabel(int bytes) =>
      '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  String _explain(Object? failure) {
    final l = AppLocalizations.of(context);
    if (failure is AppException) {
      switch (failure.code) {
        case FormCheckRepository.missingBucket:
          return l.formCheckMissingBucket;
        case FormCheckRepository.noCoach:
          return l.formCheckNoCoach;
        case 'demo':
          return l.formCheckDemo;
        case 'incomplete':
          return l.formCheckHelper;
        case 'timeout':
          return l.formCheckUploadSlow;
      }
    }
    return '${l.formCheckFailed} ${failure ?? ''}'.trim();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_preview, _revision]),
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final l = AppLocalizations.of(context);
    final clip = _controller.state.clip;
    final sent = _controller.state.sent;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 30, 12, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const Icon(Icons.arrow_back,
                        size: 22, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Text(l.formCheckTitle,
                      style: AppTypography.screenTitle
                          .copyWith(fontSize: 26, height: 0.95)),
                  const Spacer(),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _framingGuide(clip != null, l),
                    const SizedBox(height: 14),
                    Text(l.exerciseWord,
                        style: AppTypography.label.copyWith(
                            fontSize: 12, color: AppColors.textMuted)),
                    const SizedBox(height: 6),
                    _field(
                      child: TextField(
                        controller: _exercise,
                        onChanged: _controller.setExerciseName,
                        style: AppTypography.label.copyWith(fontSize: 14),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: l.formCheckExerciseHint,
                          hintStyle:
                              AppTypography.subtitle.copyWith(fontSize: 13),
                        ),
                      ),
                    ),
                    if (!_noCoach) ...[
                      const SizedBox(height: 12),
                      Text(l.formCheckNoteLabel,
                          style: AppTypography.label.copyWith(
                              fontSize: 12, color: AppColors.textMuted)),
                      const SizedBox(height: 6),
                      _field(
                        child: TextField(
                          controller: _note,
                          onChanged: _controller.setNote,
                          maxLines: 2,
                          style: AppTypography.label.copyWith(fontSize: 13.5),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: l.formCheckNoteHint,
                            hintStyle:
                                AppTypography.subtitle.copyWith(fontSize: 13),
                          ),
                        ),
                      ),
                    ],
                    if (_noCoach && _analysis.state.isRunning) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.red),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${_analysisText.stage(_analysis.state.progress.stage)} · ${_analysis.state.progress.percent}%',
                            style: AppTypography.subtitle.copyWith(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ],
                    if (_noCoach && _analysis.state.report != null)
                      FormCheckReport(
                        report: _analysis.state.report!,
                        text: _analysisText,
                        exerciseName: _controller.state.exerciseName.trim(),
                      ),
                    if (_noCoach && _analysis.state.status == FormCheckAnalysisStatus.failed) ...[
                      const SizedBox(height: 10),
                      Text(
                        _analysis.state.failureReason == null
                            ? l.formCheckAnalysisFailed
                            : _analysisText.failure(_analysis.state.failureReason),
                        style: AppTypography.caption
                            .copyWith(fontSize: 12, color: AppColors.red),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      clip == null
                          ? l.formCheckHelper
                          : '${clip.name} - ${l.formCheckReady}',
                      style: AppTypography.subtitle
                          .copyWith(fontSize: 12.5, height: 1.5),
                    ),
                    if (_controller.busy) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.red),
                          ),
                          const SizedBox(width: 10),
                          // The size is why it takes a while: saying it turns a
                          // stalled button into an upload he can judge.
                          Text(
                              '${l.formCheckSending} · ${_sizeLabel(clip?.bytes.length ?? 0)}',
                              style: AppTypography.subtitle
                                  .copyWith(fontSize: 12.5)),
                        ],
                      ),
                    ],
                    if (sent != null) ...[
                      const SizedBox(height: 10),
                      Text(l.sentToCoach(sent.exerciseName),
                          style: AppTypography.subtitle.copyWith(
                              fontSize: 12.5, color: AppColors.green)),
                    ],
                    if (_preview.message != null) ...[
                      const SizedBox(height: 10),
                      Text(_preview.message!,
                          style: AppTypography.caption.copyWith(
                              fontSize: 12,
                              color: _preview.messageIsError
                                  ? AppColors.red
                                  : AppColors.textMuted)),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton.icon(
                            onPressed: _controller.busy
                                ? null
                                : () => _pick(camera: true),
                            icon: const Icon(Icons.videocam_outlined, size: 18),
                            label: Text(l.formCheckRecord,
                                style: AppTypography.label
                                    .copyWith(fontSize: 12.5)),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.border),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton.icon(
                            onPressed: _controller.busy
                                ? null
                                : () => _pick(camera: false),
                            icon: const Icon(Icons.photo_library_outlined,
                                size: 18),
                            label: Text(
                                clip == null
                                    ? l.formCheckPickClip
                                    : l.formCheckChangeClip,
                                style: AppTypography.label
                                    .copyWith(fontSize: 12.5)),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.border),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _noCoach
                          ? (_analysis.isAvailable &&
                                  _controller.state.clip != null &&
                                  _controller.state.exerciseName.trim().isNotEmpty &&
                                  !_analysis.state.isRunning
                              ? _analyse
                              : null)
                          : (_controller.canSend && !_controller.busy ? _send : null),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red,
                        disabledBackgroundColor: AppColors.surfaceRaised,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        _noCoach
                            ? (_analysis.state.isRunning
                                ? l.formCheckAnalysing
                                : l.formCheckAnalyse)
                            : (_controller.failure != null && _controller.fileIsStored
                                ? l.formCheckRetry
                                : l.formCheckSend),
                        style: AppTypography.label.copyWith(
                            fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({required Widget child}) => Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.hairline),
        ),
        child: child,
      );

  /// His frame: the corner brackets and the timer badge, over his gym still.
  Widget _framingGuide(bool hasClip, AppLocalizations l) {
    return AspectRatio(
      aspectRatio: 685 / 520,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _framePicture(),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x66000000), Color(0x11000000)],
                ),
              ),
            ),
            const FormCheckCorners(),
            Positioned(
              left: 14,
              top: 14,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xCC050505),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: const Color(0x33FFFFFF)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                          color: AppColors.red, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 7),
                    Text(hasClip ? l.formCheckReady : '00:00',
                        style: AppTypography.label.copyWith(fontSize: 12.5)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// What fills the frame: his own clip once he has one, the gym still before
  /// that. A tap on the clip pauses and resumes it.
  Widget _framePicture() {
    final video = _preview.video;
    if (video == null || !video.value.isInitialized) {
      return Image.asset('assets/images/formcheck.jpg', fit: BoxFit.cover);
    }
    final size = video.value.size;
    return GestureDetector(
      onTap: _togglePlayback,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: size.width == 0 ? 1 : size.width,
              height: size.height == 0 ? 1 : size.height,
              child: VideoPlayer(video),
            ),
          ),
          if (!video.value.isPlaying)
            const Center(
              child: Icon(Icons.play_circle_fill_rounded,
                  size: 56, color: Color(0xE6FFFFFF)),
            ),
        ],
      ),
    );
  }
}
