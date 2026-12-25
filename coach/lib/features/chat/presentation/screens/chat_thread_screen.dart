import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/image_compressor.dart';
import '../../../../core/services/photo_picker.dart';
import '../../../../core/services/voice_recorder.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../di/chat_module.dart';
import '../../domain/chat_message.dart';
import '../chat_thread_cubit.dart';
import '../pending_message.dart';
import '../widgets/chat_day_divider.dart';
import '../widgets/chat_message_row.dart';
import '../../../../core/observability/app_log.dart';

part 'chat_thread_screen_sections.dart';

/// One thread with one client.
///
/// Sending is real: the field clears only after the insert returns, and a failed
/// send keeps the words and says why. The thread is live while it is open; when
/// the socket is not feeding it, the screen says when it last read instead of
/// pretending to be live.
class ChatThreadScreen extends StatefulWidget {
  const ChatThreadScreen({
    super.key,
    required this.clientId,
    required this.clientName,
    this.avatarUrl,
    this.controller,
  });

  final String clientId;
  final String clientName;
  final String? avatarUrl;
  final ChatThreadCubit? controller;

  @override
  State<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<ChatThreadScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  ChatThreadCubit? _cubit;
  bool _landedOnNewest = false;
  final VoiceRecorder _recorder = VoiceRecorder();
  Timer? _tick;
  bool _recording = false;
  int _recordedSeconds = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cubit != null) return;
    // The thread's cubit comes from the feature's own container, so a screen
    // never builds its dependencies itself.
    final cubit = widget.controller ??
        chatContainer<ChatThreadCubit>(
          param1: widget.clientId,
          param2: widget.clientName,
        );
    _cubit = cubit;
    cubit.load();
    // Scrolled to the oldest message on screen: ask for the page before it.
    _scroll.addListener(_maybeLoadOlder);
  }

  void _maybeLoadOlder() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels > 48) return;
    _cubit?.loadOlder();
  }

  @override
  void dispose() {
    _scroll.removeListener(_maybeLoadOlder);
    if (widget.controller == null) _cubit?.close();
    _tick?.cancel();
    _recorder.dispose();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Puts the words on screen at once and lets the send finish behind them. A
  /// send that fails stays in the thread as a row with a retry, so nothing the
  /// coach wrote is lost and nothing has to be typed twice.
  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty) return;
    _text.clear();
    await _cubit?.queueText(body);
    _scrollToEnd();
  }

  /// Picks a picture, uploads it, and sends it. Nothing is sent when the pick
  /// is cancelled or the upload fails: the thread says what happened instead of
  /// showing a message that points at nothing.
  Future<void> _sendPhoto() async {
    final PickedPhoto? photo = await PhotoPickerService.pick();
    if (photo == null || !mounted) return;
    // A camera photo is several megabytes; the resized one reads the same and
    // uploads in a fraction of the time.
    final shrunk = await ImageCompressor.shrink(photo.bytes, photo.extension);
    if (!mounted) return;
    await _cubit?.queuePhoto(shrunk.bytes, shrunk.extension);
    _scrollToEnd();
  }

  /// Starts recording a note. The microphone may be refused, and a phone with
  /// no recorder writes no file; both are said out loud instead of a timer that
  /// counts for nothing.
  Future<void> _startRecording() async {
    if (_recording) return;
    final l = AppLocalizations.of(context);
    bool started;
    try {
      started = await _recorder.start();
    } catch (error, stack) {
      AppLog.warn('chat_thread_screen', error, stack);
      started = false;
    }
    if (!mounted) return;
    if (!started) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: ScriptText(l.chatMicDenied)));
      return;
    }
    setState(() {
      _recording = true;
      _recordedSeconds = 0;
    });
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _recordedSeconds += 1);
    });
  }

  Future<void> _cancelRecording() async {
    _tick?.cancel();
    await _recorder.cancel();
    if (!mounted) return;
    setState(() {
      _recording = false;
      _recordedSeconds = 0;
    });
  }

  Future<void> _sendRecording() async {
    final l = AppLocalizations.of(context);
    _tick?.cancel();
    final seconds = _recordedSeconds;
    setState(() => _recording = false);
    final bytes = await _recorder.stop();
    if (!mounted) return;
    setState(() => _recordedSeconds = 0);
    if (bytes == null || seconds < 1) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: ScriptText(l.chatVoiceFailed)));
      return;
    }
    await _cubit?.queueVoice(bytes, 'm4a', seconds: seconds);
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) return const SizedBox.shrink();
    return BlocBuilder<ChatThreadCubit, ChatThreadState>(
      bloc: cubit,
      builder: (context, state) => _body(context, cubit, state),
    );
  }

  /// The thread as a timeline: one divider per day, then each message under
  /// the name of whoever sent it, the client on the left and the coach on the
  /// right. A picture the client sent is drawn at the message's own width; a
  /// clip is a tile with the file it points at, never a still from a video we
  /// do not have.
  List<Widget> _timeline(AppLocalizations l, List<ChatMessage> messages, List<PendingMessage> pending) {
    final rows = <Widget>[];
    String? lastDay;
    for (var i = 0; i < messages.length; i++) {
      final message = messages[i];
      final day = DateLabels.day(l, message.sentAt);
      if (day != lastDay) {
        lastDay = day;
        rows.add(chatDayDivider(l, day, message.sentAt, first: i == 0));
      }
      rows.add(ChatMessageRow(
                      message: message,
                      senderName: _senderName(l),
                      onLongPress: () => _showMessageMenu(l, message),
                    ));
    }
    // What the coach just sent sits under the last confirmed message, in the
    // order he sent it, until the server has each one.
    for (final local in pending) {
      rows.add(_pendingBubble(l, local));
    }
    return rows;
  }

  /// A message that is on its way. It looks like the bubble it will become, and
  /// says quietly that it is still going. One that failed says so and offers
  /// the retry on the bubble itself.

  String _clockText(int? seconds) {
    if (seconds == null) return '--:--';
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  /// A long press offers the two kinds of delete. A message that never reached
  /// the server has nothing to delete.
  Future<void> _showMessageMenu(AppLocalizations l, ChatMessage message) async {
    if (message.id.startsWith('local-')) return;
    final cubit = _cubit;
    if (cubit == null) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: ScriptText(l.chatDeleteTitle,
                    style: AppTypography.label.copyWith(fontSize: 13)),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.visibility_off_outlined,
                  size: 20, color: AppColors.textMuted),
              title: ScriptText(l.chatDeleteForMe,
                  style: AppTypography.label.copyWith(fontSize: 14)),
              onTap: () => Navigator.of(sheet).pop('me'),
            ),
            if (message.fromMe)
              ListTile(
                leading: const Icon(Icons.delete_outline, size: 20, color: AppColors.red),
                title: ScriptText(l.chatDeleteForEveryone,
                    style: AppTypography.label.copyWith(fontSize: 14, color: AppColors.red)),
                onTap: () => Navigator.of(sheet).pop('everyone'),
              ),
            ListTile(
              title: ScriptText(l.chatCancel,
                  style: AppTypography.label.copyWith(
                      fontSize: 14, color: AppColors.textMuted)),
              onTap: () => Navigator.of(sheet).pop('cancel'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null || choice == 'cancel') return;
    await cubit.deleteMessage(message, forEveryone: choice == 'everyone');
  }

  /// A message taken back from both sides: one quiet row where it was.
  String _clock(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final rest = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$rest';
  }

  /// The client's whole name over his own bubbles. The first name alone was
  /// too small to read and looked like a word of its own rather than a name.
  String _senderName(AppLocalizations l) {
    final name = widget.clientName.trim();
    return name.isEmpty ? l.clientNoName : name;
  }

  Widget _avatar(AppLocalizations l) => UserAvatar(
        name: widget.clientName.isEmpty ? l.clientNoName : widget.clientName,
        photoUrl: widget.avatarUrl,
        size: 36,
      );
}

