import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/observability/app_log.dart';
import '../voice_playback_cubit.dart';

/// A recorded note: a play control, the clip's own length once it has loaded,
/// and the progress of what is playing. The length comes from the file, not
/// from a number typed beside it.
class ChatVoiceNote extends StatefulWidget {
  const ChatVoiceNote({
    super.key,
    required this.url,
    required this.mine,
    required this.label,
    this.knownSeconds,
  });

  final String url;
  final bool mine;
  final String label;

  /// The length the sender's recorder measured. Used when the player has not
  /// reported one, so a note never shows an empty length in its own bubble.
  final int? knownSeconds;

  @override
  State<ChatVoiceNote> createState() => ChatVoiceNoteState();
}

class ChatVoiceNoteState extends State<ChatVoiceNote> {
  final AudioPlayer _player = AudioPlayer();
  final VoicePlaybackCubit _playback = VoicePlaybackCubit();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // The length can arrive after setUrl: a browser reports it once it has read
    // the file's header, not when the address is handed over. Listening for it
    // is what turns "--:--" into the clip's real length on the web build.
    _player.durationStream.listen((value) {
      if (mounted && value != null) _playback.lengthKnown(value);
    });
    try {
      final length = await _player.setUrl(widget.url);
      if (mounted && length != null) _playback.lengthKnown(length);
    } catch (error, stack) {
      AppLog.warn('chat_voice_note', error, stack);
      // A clip that will not load keeps the control disabled; the bubble says
      // nothing about a length it does not have.
    }
    _player.playerStateStream.listen((state) {
      if (!mounted) return;
      _playback.playingChanged(
        state.playing && state.processingState != ProcessingState.completed,
      );
      if (state.processingState == ProcessingState.completed) _player.seek(Duration.zero);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    _playback.close();
    super.dispose();
  }

  String _format(Duration? value) {
    final known = value ?? (widget.knownSeconds == null ? null : Duration(seconds: widget.knownSeconds!));
    if (known == null) return '--:--';
    final minutes = known.inMinutes.toString().padLeft(2, '0');
    final seconds = (known.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VoicePlaybackCubit, VoicePlaybackState>(
      bloc: _playback,
      builder: (context, playback) => _bubble(context, playback),
    );
  }

  Widget _bubble(BuildContext context, VoicePlaybackState playback) {
    final accent = widget.mine ? Colors.white : AppColors.red;
    return GestureDetector(
      onTap: () async {
        if (_player.processingState == ProcessingState.loading) return;
        if (playback.playing) {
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
              decoration: BoxDecoration(color: accent.withValues(alpha: 0.16), shape: BoxShape.circle),
              child: Icon(playback.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                          size: 18, color: accent),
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
                      final total = playback.length ?? Duration.zero;
                      final value = total.inMilliseconds == 0
                          ? 0.0
                          : (position.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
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
                  ScriptText(
                    '${widget.label} · ${_format(playback.length)}',
                    style: AppTypography.caption.copyWith(
                      fontSize: 9.5,
                      color: widget.mine ? Colors.white70 : AppColors.textMuted,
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
