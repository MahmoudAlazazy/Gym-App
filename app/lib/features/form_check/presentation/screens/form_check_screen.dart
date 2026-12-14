import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/services/document_picker.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/demo_badge.dart';
import '../../domain/entities/form_check_clip.dart';

/// Reference: "FORM CHECK" - his frame with the corner brackets, the recording
/// timer and the lifter.
///
/// What this screen does: takes a clip the client already recorded and sends it
/// to his coach, who is the one who checks form. What it does not do: film.
/// In-app recording needs a camera plugin and is not built, so the copy says
/// "pick the clip you recorded" rather than showing a record button that would
/// do nothing.
class FormCheckScreen extends StatefulWidget {
  const FormCheckScreen({
    super.key,
    this.onPickClip,
    this.onSend,
    this.exerciseName = '',
  });

  /// Picks a clip from the phone. Null means cancelled.
  final Future<PickedDocument?> Function()? onPickClip;

  /// Sends the picked clip. Null means demo: nothing leaves the phone.
  final Future<FormCheckClip> Function(String exerciseName, PickedDocument clip)? onSend;

  final String exerciseName;

  @override
  State<FormCheckScreen> createState() => _FormCheckScreenState();
}

class _FormCheckScreenState extends State<FormCheckScreen> {
  late final TextEditingController _exercise =
      TextEditingController(text: widget.exerciseName);
  PickedDocument? _clip;
  bool _sending = false;
  String? _error;
  FormCheckClip? _sent;

  @override
  void dispose() {
    _exercise.dispose();
    super.dispose();
  }

  bool get _isDemo => widget.onSend == null;

  Future<void> _pick() async {
    final pick = widget.onPickClip;
    if (pick == null) {
      setState(() => _error = 'Demo mode: nothing was picked.');
      return;
    }
    final clip = await pick();
    if (!mounted || clip == null) return;
    if (clip.bytes.length > DocumentPicker.maxVideoBytes) {
      setState(() => _error = 'That clip is larger than 60 MB.');
      return;
    }
    setState(() {
      _clip = clip;
      _error = null;
      _sent = null;
    });
  }

  Future<void> _send() async {
    final clip = _clip;
    final name = _exercise.text.trim();
    if (clip == null || name.isEmpty) return;
    final send = widget.onSend;
    if (send == null) {
      setState(() => _error = 'Demo mode: the clip was not sent.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final sent = await send(name, clip);
      if (!mounted) return;
      setState(() {
        _sent = sent;
        _clip = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Not sent: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final clip = _clip;
    final canSend = clip != null && _exercise.text.trim().isNotEmpty && !_sending;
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
                    child: const Icon(Icons.arrow_back, size: 22, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Text(AppLocalizations.of(context).formCheckTitle,
                      style: AppTypography.screenTitle.copyWith(fontSize: 26, height: 0.95)),
                  const Spacer(),
                  if (_isDemo) const DemoBadge(),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _framingGuide(clip),
                    const SizedBox(height: 14),
                    Text(AppLocalizations.of(context).exerciseWord,
                        style: AppTypography.label.copyWith(fontSize: 12, color: AppColors.textMuted)),
                    const SizedBox(height: 6),
                    Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: TextField(
                        controller: _exercise,
                        onChanged: (_) => setState(() {}),
                        style: AppTypography.label.copyWith(fontSize: 14),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: AppLocalizations.of(context).formCheckExerciseHint,
                          hintStyle: AppTypography.subtitle.copyWith(fontSize: 13),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      clip == null
                          ? 'Pick the clip you recorded. Your coach checks the form and replies in chat.'
                          : '${clip.name} - ready to send.',
                      style: AppTypography.subtitle.copyWith(fontSize: 12.5, height: 1.5),
                    ),
                    if (_sent != null) ...[
                      const SizedBox(height: 10),
                      Text(AppLocalizations.of(context).sentToCoach(_sent!.exerciseName),
                          style: AppTypography.subtitle
                              .copyWith(fontSize: 12.5, color: AppColors.green)),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(_error!,
                          style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.red)),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: _pick,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(clip == null ? 'Pick a clip' : 'Change clip',
                            style: AppTypography.label.copyWith(fontSize: 13.5)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: canSend ? _send : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.red,
                          disabledBackgroundColor: AppColors.surfaceRaised,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(_sending ? 'Sending...' : 'Send to coach',
                            style: AppTypography.label.copyWith(
                                fontSize: 13.5, fontWeight: FontWeight.w700)),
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

  /// His frame: the corner brackets and the timer badge, over his gym still.
  Widget _framingGuide(PickedDocument? clip) {
    return AspectRatio(
      aspectRatio: 685 / 520,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/images/formcheck.jpg', fit: BoxFit.cover),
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                    Text(clip == null ? '00:00' : 'READY',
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
      <Offset>[const Offset(inset, inset + arm), const Offset(inset, inset), const Offset(inset + arm, inset)],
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
