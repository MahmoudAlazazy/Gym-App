import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/services/document_picker.dart';
import '../../../../core/services/video_picker.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/demo_badge.dart';
import '../../data/repositories/form_check_repository_impl.dart';
import 'dart:async';

import '../form_check_send_cubit.dart';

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
    this.picker = const VideoPicker(),
    this.exerciseName = '',
  });

  /// Null means this build has no backend: the screen says so and sends nothing.
  final FormCheckSendCubit? controller;

  final VideoPicker picker;

  final String exerciseName;

  @override
  State<FormCheckScreen> createState() => _FormCheckScreenState();
}

class _FormCheckScreenState extends State<FormCheckScreen> {
  StreamSubscription<FormCheckSendState>? _subscription;
  late final FormCheckSendCubit _controller =
      widget.controller ?? FormCheckSendCubit();
  late final TextEditingController _exercise =
      TextEditingController(text: widget.exerciseName);
  final TextEditingController _note = TextEditingController();

  /// A message for the client, in his own language, for a failure the database
  /// or the phone produced.
  String? _message;
  bool _messageIsError = false;

  /// The clip he chose, playing in his frame in place of the still. Null until
  /// he records or picks one, and null again if the file cannot be played.
  VideoPlayerController? _video;

  @override
  void initState() {
    super.initState();
    if (widget.exerciseName.isNotEmpty)
      _controller.setExerciseName(widget.exerciseName);
    _subscription = _controller.stream.listen((_) => _rebuild());
  }

  @override
  void dispose() {
    _video?.dispose();
    _subscription?.cancel();
    if (widget.controller == null) _controller.close();
    _exercise.dispose();
    _note.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Future<void> _pick({required bool camera}) async {
    setState(() {
      _message = null;
      _messageIsError = false;
    });
    try {
      final picked =
          camera ? await widget.picker.record() : await widget.picker.browse();
      if (!mounted || picked == null) return; // cancelled
      if (picked.document.bytes.length > DocumentPicker.maxVideoBytes) {
        setState(() {
          _message = AppLocalizations.of(context).formCheckTooBig;
          _messageIsError = true;
        });
        return;
      }
      _controller.chooseClip(picked.document,
          durationSeconds: picked.durationSeconds);
      await _playClip(picked.document);
    } on AppPickerException catch (e) {
      if (!mounted) return;
      setState(() {
        _message = switch (e.code) {
          VideoPicker.cameraDenied =>
            AppLocalizations.of(context).formCheckCameraDenied,
          VideoPicker.tooBig => AppLocalizations.of(context).formCheckTooBig,
          _ => e.code,
        };
        _messageIsError = true;
      });
    }
  }

  /// Puts the clip he chose into the frame and starts it, so he sees the set he
  /// is about to send rather than a stock photo of somebody else lifting.
  Future<void> _playClip(PickedDocument clip) async {
    final previous = _video;
    setState(() => _video = null);
    await previous?.dispose();
    VideoPlayerController next;
    try {
      // The picker hands back bytes, and the player reads a file: the clip is
      // written once to the cache so it can be seen before it is sent.
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/formcheck-preview.${clip.extension}');
      await file.writeAsBytes(clip.bytes, flush: true);
      next = VideoPlayerController.file(file);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = AppLocalizations.of(context).formCheckPreviewFailed;
        _messageIsError = true;
      });
      return;
    }
    try {
      await next.initialize();
      await next.setLooping(true);
      await next.play();
      if (!mounted) {
        await next.dispose();
        return;
      }
      setState(() => _video = next);
    } catch (_) {
      // A clip the phone cannot decode leaves the still in place; the send
      // still carries the file itself, so nothing is lost.
      await next.dispose();
      if (!mounted) return;
      setState(() {
        _message = AppLocalizations.of(context).formCheckPreviewFailed;
        _messageIsError = true;
      });
    }
  }

  void _togglePlayback() {
    final video = _video;
    if (video == null || !video.value.isInitialized) return;
    setState(() {
      video.value.isPlaying ? video.pause() : video.play();
    });
  }

  Future<void> _send() async {
    setState(() {
      _message = null;
      _messageIsError = false;
    });
    try {
      final ok = await _controller.send();
      if (!mounted) return;
      setState(() {
        if (ok) {
          _messageIsError = false;
          _message = null;
        } else {
          _message = _explain(_controller.failure);
          _messageIsError = true;
        }
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _message = _explain(e);
        _messageIsError = true;
      });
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
        case FormCheckRepositoryImpl.missingBucket:
          return l.formCheckMissingBucket;
        case FormCheckRepositoryImpl.noCoach:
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
                  if (_controller.isDemo) const DemoBadge(),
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
                    if (_message != null) ...[
                      const SizedBox(height: 10),
                      Text(_message!,
                          style: AppTypography.caption.copyWith(
                              fontSize: 12,
                              color: _messageIsError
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
                      onPressed: _controller.canSend && !_controller.busy
                          ? _send
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red,
                        disabledBackgroundColor: AppColors.surfaceRaised,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        _controller.failure != null && _controller.fileIsStored
                            ? l.formCheckRetry
                            : l.formCheckSend,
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
            const _Corners(),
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
    final video = _video;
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

/// The four red corner brackets from his reference.
class _Corners extends StatelessWidget {
  const _Corners();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _CornerPainter(), size: Size.infinite);
  }
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.red
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const inset = 12.0;
    const arm = 26.0;
    final corners = <List<Offset>>[
      <Offset>[
        const Offset(inset, inset + arm),
        const Offset(inset, inset),
        const Offset(inset + arm, inset),
      ],
      <Offset>[
        Offset(size.width - inset - arm, inset),
        Offset(size.width - inset, inset),
        Offset(size.width - inset, inset + arm),
      ],
      <Offset>[
        Offset(inset, size.height - inset - arm),
        Offset(inset, size.height - inset),
        Offset(inset + arm, size.height - inset),
      ],
      <Offset>[
        Offset(size.width - inset - arm, size.height - inset),
        Offset(size.width - inset, size.height - inset),
        Offset(size.width - inset, size.height - arm - inset),
      ],
    ];
    for (final c in corners) {
      final path = Path()
        ..moveTo(c[0].dx, c[0].dy)
        ..lineTo(c[1].dx, c[1].dy)
        ..lineTo(c[2].dx, c[2].dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
