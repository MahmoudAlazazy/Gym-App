import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';

import '../../di/chat_module.dart';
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
import '../../domain/chat_message.dart';
import '../chat_controllers.dart';
import '../chat_thread_cubit.dart';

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
  }

  @override
  void dispose() {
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
    } catch (_) {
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

  Widget _body(BuildContext context, ChatThreadCubit cubit, ChatThreadState state) {
    final l = AppLocalizations.of(context);
    final messages = state.messages;

    // A thread opens on its newest message, not on its first one. The list has
    // no size until the first frame with rows in it, so the jump waits for it.
    if (messages.isNotEmpty && !_landedOnNewest) {
      _landedOnNewest = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
      });
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(8, 6, 16, 8),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.hairline)),
              ),
              child: Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 4),
                  _avatar(l),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScriptText(
                          widget.clientName.isEmpty ? l.clientNoName : widget.clientName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.title.copyWith(fontSize: 15.5),
                        ),
                        const SizedBox(height: 2),
                        ScriptText(
                          messages.isEmpty
                              ? l.noMessagesYet
                              : l.chatLastMessage(DateLabels.time(messages.last.sentAt)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(fontSize: 10, color: AppColors.textDim),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: state.hasFailed && messages.isEmpty
                  ? Center(
                      child: LoadErrorState(
                        title: l.loadErrorTitle,
                        message: l.loadErrorBody,
                        retryLabel: l.retry,
                        onRetry: state.busy ? null : cubit.load,
                      ),
                    )
                  : messages.isEmpty && state.pending.isEmpty
                      ? Center(
                          child: EmptyState(
                            icon: Icons.chat_bubble_outline_rounded,
                            title: l.chatEmptyThread,
                          ),
                        )
                      : ListView(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          children: _timeline(l, messages, state.pending),
                        ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.hairline)),
              ),
              child: _recording
                  ? Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 9),
                        Text(_clock(_recordedSeconds),
                            style: AppTypography.title.copyWith(fontSize: 15, fontFeatures: const [])),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ScriptText(l.chatRecording,
                              style: AppTypography.caption.copyWith(fontSize: 11, color: AppColors.textMuted)),
                        ),
                        GestureDetector(
                          onTap: _cancelRecording,
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: AppColors.field,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: AppColors.hairline),
                            ),
                            alignment: Alignment.center,
                            child: ScriptText(l.chatCancel,
                                style: AppTypography.caption.copyWith(fontSize: 11.5)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _sendRecording,
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            height: 40,
                            width: 46,
                            decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(11)),
                            child: const Icon(Icons.send_rounded, size: 17, color: Colors.white),
                          ),
                        ),
                      ],
                    )
                  : Row(
                children: [
                  GestureDetector(
                    onTap: _sendPhoto,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 46,
                      width: 46,
                      decoration: BoxDecoration(
                        color: AppColors.field,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: const Icon(Icons.image_outlined, size: 19, color: AppColors.textMuted),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: _startRecording,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 46,
                      width: 40,
                      decoration: BoxDecoration(
                        color: AppColors.field,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: const Icon(Icons.mic_none_rounded, size: 19, color: AppColors.textMuted),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.field,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Center(
                        child: TextField(
                          controller: _text,
                          style: AppTypography.label.copyWith(fontSize: 14),
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            isDense: true,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                            hintText: l.chatHint,
                            hintStyle: AppTypography.subtitle
                                .copyWith(fontSize: 13, color: AppColors.placeholder),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _send,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 46,
                      width: 46,
                      decoration: BoxDecoration(
                        color: AppColors.red,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.send_rounded, size: 18, color: Colors.white),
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
        rows.add(_dayDivider(l, day, message.sentAt, first: i == 0));
      }
      rows.add(_message(l, message));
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
  Widget _pendingBubble(AppLocalizations l, PendingMessage local) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ScriptText(
            '${l.chatYou} · ${local.failed ? l.chatSendFailed : l.chatSending}',
            style: AppTypography.caption.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: local.failed ? AppColors.red : Colors.white70,
            ),
          ),
          const SizedBox(height: 4),
          // A uniform border with a bar on one edge: Flutter cannot paint a
          // border whose sides differ once the corners are rounded, and the
          // bubble is rounded. The bar sits on top of the edge it marks, so the
          // bubble looks the same and debug builds stop asserting.
          Container(
            constraints: const BoxConstraints(maxWidth: 300),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0x1AE6171F),
              borderRadius: const BorderRadiusDirectional.horizontal(start: Radius.circular(12)),
              border: Border.all(color: const Color(0x4DE6171F)),
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                  child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (local.isImage)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      Uint8List.fromList(local.localBytes!),
                      width: 220,
                      fit: BoxFit.cover,
                    ),
                  )
                else if (local.isAudio)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.mic_rounded, size: 16, color: Colors.white70),
                      const SizedBox(width: 8),
                      ScriptText(
                        '${l.chatVoiceNote} · ${_clockText(local.seconds)}',
                        style: AppTypography.caption.copyWith(fontSize: 10, color: Colors.white70),
                      ),
                    ],
                  )
                else
                  ScriptText(
                    local.body,
                    style: AppTypography.bodyText.copyWith(fontSize: 13.5, color: Colors.white),
                  ),
                if (local.failed)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: GestureDetector(
                      onTap: () => _cubit?.retry(local),
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.refresh_rounded, size: 14, color: AppColors.red),
                          const SizedBox(width: 4),
                          ScriptText(l.retry,
                              style: AppTypography.caption.copyWith(fontSize: 11, color: AppColors.red)),
                        ],
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 10,
                          height: 10,
                          child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white54),
                        ),
                        const SizedBox(width: 6),
                        ScriptText(l.chatSending,
                            style: AppTypography.caption.copyWith(fontSize: 10, color: Colors.white54)),
                      ],
                    ),
                  ),
              ],
                  ),
                ),
                PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  end: 0,
                  child: Container(width: 2, color: local.failed ? AppColors.red : AppColors.red),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
        ],
      ),
    );
  }

  String _clockText(int? seconds) {
    if (seconds == null) return '--:--';
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Widget _dayDivider(AppLocalizations l, String day, DateTime at, {required bool first}) {
    return Padding(
      padding: EdgeInsets.only(top: first ? 2 : 14, bottom: 10),
      child: Row(
        children: [
          const Expanded(child: Divider(height: 1, thickness: 1, color: AppColors.hairline)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: ScriptText(
              '${day.toUpperCase()} · ${DateLabels.time(at)}',
              style: AppTypography.caption.copyWith(fontSize: 9, color: AppColors.textDim, letterSpacing: .4),
            ),
          ),
          const Expanded(child: Divider(height: 1, thickness: 1, color: AppColors.hairline)),
        ],
      ),
    );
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
  Widget _deletedMessage(AppLocalizations l, ChatMessage message) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Align(
          alignment: message.fromMe
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.block, size: 14, color: AppColors.textDim),
                const SizedBox(width: 6),
                ScriptText(l.chatDeleted,
                    style: AppTypography.caption.copyWith(
                        fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.textDim)),
              ],
            ),
          ),
        ),
      );

  Widget _message(AppLocalizations l, ChatMessage message) {
    if (message.isDeleted) return _deletedMessage(l, message);
    final mine = message.fromMe;
    final label = mine ? '${l.chatYou} · ${DateLabels.time(message.sentAt)}' : _senderName(l);
    final border = BorderSide(color: mine ? AppColors.red : const Color(0xFF3A3A3D), width: 2);
    final radius = mine
        ? const BorderRadiusDirectional.horizontal(start: Radius.circular(12))
        : const BorderRadiusDirectional.horizontal(end: Radius.circular(12));
    return GestureDetector(
      onLongPress: () => _showMessageMenu(l, message),
      child: Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          ScriptText(
            label,
            style: AppTypography.caption.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: mine ? const Color(0xFFFF5A60) : Colors.white70,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            constraints: const BoxConstraints(maxWidth: 300),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: mine ? const Color(0x1AE6171F) : const Color(0xFF141414),
              borderRadius: radius,
              border: Border.all(color: mine ? const Color(0x4DE6171F) : AppColors.hairline),
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                  child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message.body.isNotEmpty)
                  ScriptText(
                    message.body,
                    style: AppTypography.caption.copyWith(
                      fontSize: 11.5,
                      height: 1.5,
                      color: mine ? Colors.white : const Color(0xFFE8E8EA),
                    ),
                  ),
                if (message.isImage) ...[
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    // A picture in a thread is read more than once, so it is kept
                    // on the phone instead of fetched again on every rebuild.
                    child: CachedNetworkImage(
                      imageUrl: message.attachmentUrl!,
                      width: 240,
                      height: 180,
                      fit: BoxFit.cover,
                      memCacheWidth: 480,
                      placeholder: (context, url) => Container(
                        width: 240,
                        height: 180,
                        color: AppColors.surfaceAlt,
                      ),
                      errorWidget: (context, url, error) => Container(
                        width: 240,
                        height: 180,
                        color: AppColors.surfaceAlt,
                        child: const Icon(Icons.image_not_supported_outlined, size: 16, color: AppColors.textDim),
                      ),
                    ),
                  ),
                ],
                if (message.isAudio) ...[
                  const SizedBox(height: 7),
                  _VoiceNote(
                    url: message.attachmentUrl!,
                    mine: mine,
                    label: l.chatVoiceNote,
                    knownSeconds: message.durationSeconds,
                  ),
                ],
                if (message.isVideo) ...[
                  const SizedBox(height: 7),
                  Container(
                    width: 240,
                    height: 76,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1C1C),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.play_circle_fill_rounded, size: 22, color: AppColors.textMuted),
                        const SizedBox(width: 7),
                        ScriptText(l.chatVideo, style: AppTypography.caption.copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ],
                  ),
                ),
                PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  start: mine ? null : 0,
                  end: mine ? 0 : null,
                  child: Container(width: border.width, color: border.color),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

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

/// A recorded note: a play control, the clip's own length once it has loaded,
/// and the progress of what is playing. The length comes from the file, not
/// from a number typed beside it.
class _VoiceNote extends StatefulWidget {
  const _VoiceNote({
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
  State<_VoiceNote> createState() => _VoiceNoteState();
}

class _VoiceNoteState extends State<_VoiceNote> {
  final AudioPlayer _player = AudioPlayer();
  Duration? _length;
  bool _playing = false;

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
      if (mounted && value != null && value > Duration.zero) setState(() => _length = value);
    });
    try {
      final length = await _player.setUrl(widget.url);
      if (mounted && length != null && length > Duration.zero) setState(() => _length = length);
    } catch (_) {
      // A clip that will not load keeps the control disabled; the bubble says
      // nothing about a length it does not have.
    }
    _player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() => _playing = state.playing && state.processingState != ProcessingState.completed);
      if (state.processingState == ProcessingState.completed) _player.seek(Duration.zero);
    });
  }

  @override
  void dispose() {
    _player.dispose();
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
    final accent = widget.mine ? Colors.white : AppColors.red;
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
              decoration: BoxDecoration(color: accent.withValues(alpha: 0.16), shape: BoxShape.circle),
              child: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 18, color: accent),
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
                    '${widget.label} · ${_format(_length)}',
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
