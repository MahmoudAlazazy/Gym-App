import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';

/// A clip in the thread: the first frame as its own picture, a play badge on
/// it, and a tap that opens it in a player. A clip that will not decode keeps
/// the badge and the tap, so it is never a file name in a bubble.
class ChatClipBubble extends StatefulWidget {
  const ChatClipBubble({required this.url, required this.mine});

  final String url;
  final bool mine;

  @override
  State<ChatClipBubble> createState() => ChatClipBubbleState();
}

class ChatClipBubbleState extends State<ChatClipBubble> {
  late final VideoPlayerController _controller =
      VideoPlayerController.networkUrl(Uri.parse(widget.url));
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      await _controller.initialize();
      // The first frame, held: the bubble is a still until he taps it.
      await _controller.seekTo(Duration.zero);
      if (!mounted) return;
      setState(() => _ready = true);
    } catch (_) {
      // Not decodable here: the play badge still opens the player, which gets
      // its own chance with the same file.
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ratio = _ready && _controller.value.aspectRatio > 0
        ? _controller.value.aspectRatio
        : 16 / 9;
    return Semantics(
      button: true,
      label: l.chatPlayVideo,
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => ChatClipPage(url: widget.url))),
        child: SizedBox(
          width: 240,
          child: AspectRatio(
            aspectRatio: ratio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_ready)
                  FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: _controller.value.size.width,
                      height: _controller.value.size.height,
                      child: VideoPlayer(_controller),
                    ),
                  )
                else
                  const ColoredBox(color: Color(0xFF141414)),
                Center(
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                        color: Colors.black54, shape: BoxShape.circle),
                    child: const Icon(Icons.play_arrow_rounded,
                        color: Colors.white, size: 30),
                  ),
                ),
                // The camera in the corner: the badge says "play me", this says
                // "this is a clip" before he looks at the picture at all.
                PositionedDirectional(
                  top: 8,
                  start: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(Icons.videocam_rounded,
                        size: 13, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The clip on its own, over black, with the bar under it and one tap to stop
/// or start.
class ChatClipPage extends StatefulWidget {
  const ChatClipPage({required this.url});

  final String url;

  @override
  State<ChatClipPage> createState() => ChatClipPageState();
}

class ChatClipPageState extends State<ChatClipPage> {
  late final VideoPlayerController _controller =
      VideoPlayerController.networkUrl(Uri.parse(widget.url));
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      await _controller.initialize();
      if (!mounted) return;
      setState(() => _ready = true);
      await _controller.play();
    } catch (_) {
      if (!mounted) return;
      setState(() => _ready = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: _ready
                  ? GestureDetector(
                      onTap: () => setState(() {
                        _controller.value.isPlaying
                            ? _controller.pause()
                            : _controller.play();
                      }),
                      child: AspectRatio(
                        aspectRatio: _controller.value.aspectRatio,
                        child: VideoPlayer(_controller),
                      ),
                    )
                  : Text(l.chatVideoUnavailable,
                      style: AppTypography.subtitle
                          .copyWith(color: Colors.white70, fontSize: 14)),
            ),
            PositionedDirectional(
              top: 4,
              end: 4,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            if (_ready)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: VideoProgressIndicator(_controller,
                    allowScrubbing: true,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8)),
              ),
          ],
        ),
      ),
    );
  }
}

/// A recorded note: a play control, the note's own length once the player has
/// read the file, and how far it has played. The length shown before that is
/// the one the sender's recorder measured, so a note never sits there with an
/// empty time; a note the phone cannot decode says so instead of looking dead.
class ChatVoiceNote extends StatefulWidget {
  const ChatVoiceNote({
    required this.url,
    required this.mine,
    required this.label,
    required this.unavailable,
    this.knownSeconds,
  });

  final String url;
  final bool mine;
  final String label;
  final String unavailable;
  final int? knownSeconds;

  @override
  State<ChatVoiceNote> createState() => ChatVoiceNoteState();
}

class ChatVoiceNoteState extends State<ChatVoiceNote> {
  final AudioPlayer _player = AudioPlayer();
  Duration? _length;
  bool _playing = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _player.durationStream.listen((value) {
      if (mounted && value != null && value > Duration.zero) {
        setState(() => _length = value);
      }
    });
    try {
      final length = await _player.setUrl(widget.url);
      if (mounted && length != null && length > Duration.zero) {
        setState(() => _length = length);
      }
    } catch (_) {
      // A file that will not load is said out loud: a control that does
      // nothing when tapped reads as a broken screen, not a broken file.
      if (mounted) setState(() => _failed = true);
    }
    _player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() => _playing =
          state.playing && state.processingState != ProcessingState.completed);
      if (state.processingState == ProcessingState.completed) {
        _player.seek(Duration.zero);
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  String _format(Duration? value) {
    final known = value ??
        (widget.knownSeconds == null
            ? null
            : Duration(seconds: widget.knownSeconds!));
    if (known == null) return '--:--';
    final minutes = known.inMinutes.toString().padLeft(2, '0');
    final seconds = (known.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.mine ? Colors.white : AppColors.red;
    if (_failed) {
      return SizedBox(
        width: 190,
        child: Row(
          children: [
            Icon(Icons.mic_off_rounded, size: 18, color: accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(widget.unavailable,
                  style: AppTypography.caption
                      .copyWith(fontSize: 10, color: accent)),
            ),
          ],
        ),
      );
    }
    return GestureDetector(
      onTap: () async {
        if (_player.processingState == ProcessingState.loading) return;
        if (_playing) {
          await _player.pause();
        } else {
          await _player.play();
        }
      },
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 190,
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  shape: BoxShape.circle),
              child: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 18,
                  color: accent),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StreamBuilder<Duration>(
                    stream: _player.positionStream,
                    builder: (context, snapshot) {
                      final position = snapshot.data ?? Duration.zero;
                      final total = _length ?? Duration.zero;
                      final value = total.inMilliseconds == 0
                          ? 0.0
                          : (position.inMilliseconds / total.inMilliseconds)
                              .clamp(0.0, 1.0);
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: value,
                          minHeight: 3,
                          backgroundColor: accent.withValues(alpha: 0.25),
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${widget.label} · ${_format(_length)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      fontSize: 9.5,
                      color: widget.mine
                          ? Colors.white70
                          : AppColors.textSecondary,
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
}
