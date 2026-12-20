import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter/services.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/services/document_picker.dart';
import '../../../../core/services/video_compressor.dart';
import '../../../../core/services/media_shrink.dart';
import '../../../../core/services/voice_recorder.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/demo_badge.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/entities/chat_attachment.dart';
import '../../domain/entities/chat_message.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../chat_thread_cubit.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/error/app_failure.dart';

/// The client's thread with his coach, from `chat_messages`.
///
/// Sending is real: the field clears only after the insert returns, and a failed
/// send keeps the words, says why, and offers the retry. In demo mode nothing is
/// sent and the badge says so, because a bubble that looks sent but never left
/// is the worst of both.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    this.cubit,
    this.coachName,

    this.pickImage,
  });

  final ChatThreadCubit? cubit;
  final String? coachName;

  /// Opens the meal check-in from the conversation. Null when the screen is
  /// shown without a way to log a meal.

  /// Injected so a test can hand the screen a photo without a platform picker.
  /// The default is the phone's own gallery.
  final Future<ChatAttachment?> Function()? pickImage;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  bool _sending = false;
  DateTime? _loadedAt;

  /// The microphone, and the state of one note being recorded. The recorder is
  /// opened on the first recording rather than with the screen, so reading a
  /// thread never asks for the microphone.
  final VoiceRecorder _recorder = VoiceRecorder();
  Timer? _recordTick;
  bool _recording = false;
  int _recordedSeconds = 0;

  /// The longest note this composer records. A chat note is a sentence, not a
  /// call: at three minutes it stops itself and sends what it has.
  static const int _maxVoiceSeconds = 180;

  @override
  void initState() {
    super.initState();
    final cubit = widget.cubit;
    if (cubit != null && !cubit.state.isDemo) {
      cubit.load().then((_) {
        if (mounted) setState(() => _loadedAt = DateTime.now());
      });
    }
  }

  @override
  void dispose() {
    _recordTick?.cancel();
    _recorder.dispose();
    _text.dispose();
    super.dispose();
  }

  /// Starts a note. A refused microphone and a phone with no recorder both end
  /// here, said out loud, instead of a timer that counts for nothing.
  Future<void> _startRecording() async {
    if (_recording || _sending) return;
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
        ..showSnackBar(SnackBar(content: Text(l.chatMicDenied)));
      return;
    }
    setState(() {
      _recording = true;
      _recordedSeconds = 0;
    });
    _recordTick?.cancel();
    _recordTick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _recordedSeconds += 1);
      // The cap is the composer's own rule, so it is enforced here and not by
      // the phone: the note is sent as it stands rather than lost.
      if (_recordedSeconds >= _maxVoiceSeconds) _sendRecording();
    });
  }

  Future<void> _cancelRecording() async {
    _recordTick?.cancel();
    await _recorder.cancel();
    if (!mounted) return;
    setState(() {
      _recording = false;
      _recordedSeconds = 0;
    });
  }

  Future<void> _sendRecording() async {
    final l = AppLocalizations.of(context);
    final cubit = widget.cubit;
    _recordTick?.cancel();
    final seconds = _recordedSeconds;
    if (mounted) setState(() => _recording = false);
    Uint8List? bytes;
    try {
      bytes = await _recorder.stop();
    } catch (_) {
      bytes = null;
    }
    if (!mounted) return;
    setState(() => _recordedSeconds = 0);
    // A tap on the microphone and straight off it is a file of nothing, and a
    // note the phone could not write is the same case: say so, send nothing.
    if (bytes == null || seconds < 1) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.chatVoiceFailed)));
      return;
    }
    if (cubit == null || cubit.state.isDemo) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.demoNothingSaved)));
      return;
    }
    final attachment = ChatAttachment(
      name: 'note.m4a',
      bytes: bytes,
      // The phone records AAC in an MP4 container; the API stores that as
      // audio/mp4 and every player on both sides reads it.
      mime: 'audio/mp4',
      type: 'audio',
      seconds: seconds,
    );
    final ok = await cubit.sendAttachment(attachment);
    if (!mounted) return;
    if (ok) {
      setState(() => _loadedAt = DateTime.now());
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.chatVoiceFailed)));
    }
  }

  String _clockText(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final rest = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$rest';
  }

  List<ChatMessage> get _messages =>
      widget.cubit?.state.messages ?? _demoMessages;

  /// True when the read never reached the server. Anything else came back with
  /// an answer, and the answer is what the client needs to read.
  bool _failureIsNetwork(AppFailure failure) => failure.isNetwork;

  /// What the server actually said, when it said anything.
  String _refusalText(AppFailure? failure) =>
      failure?.message ?? '';

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    final cubit = widget.cubit;
    setState(() => _sending = true);
    if (cubit == null || cubit.state.isDemo) {
      // Demo: nothing leaves the phone.
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).demoNothingSaved)),
      );
      return;
    }
    final ok = await cubit.send(body);
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (ok) _loadedAt = DateTime.now();
    });
    if (ok) {
      _text.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).chatFailed)),
      );
    }
  }

  Future<ChatAttachment?> _pickFromGallery() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null) return null; // cancelled is a normal outcome
    // A photo leaves the phone small: the same resize the meal check-in uses.
    final bytes = MediaShrink.photo(await picked.readAsBytes());
    final name = picked.name;
    final extension =
        name.contains('.') ? name.split('.').last.toLowerCase() : 'jpg';
    return ChatAttachment(
      name: name,
      bytes: bytes,
      mime: switch (extension) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'gif' => 'image/gif',
        _ => 'image/jpeg',
      },
      type: 'image',
    );
  }

  /// What he is attaching: a photo of his plate, or a clip of a set. Both go up
  /// the same way, and the server already carries both kinds.
  Future<ChatAttachment?> _chooseAttachment() async {
    final l = AppLocalizations.of(context);
    final video = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image_outlined, color: Colors.white),
              title: Text(l.attachPhoto,
                  style: AppTypography.title.copyWith(fontSize: 15)),
              onTap: () => Navigator.of(sheet).pop(false),
            ),
            ListTile(
              leading: const Icon(Icons.videocam_outlined, color: Colors.white),
              title: Text(l.attachVideo,
                  style: AppTypography.title.copyWith(fontSize: 15)),
              onTap: () => Navigator.of(sheet).pop(true),
            ),
          ],
        ),
      ),
    );
    if (video == null || !mounted) return null;
    return video ? _pickVideo() : _pickFromGallery();
  }

  /// A clip, held to the same ten megabytes the form check uses: a chat
  /// attachment must not fill the database one tap at a time.
  Future<ChatAttachment?> _pickVideo() async {
    final XFile? picked;
    try {
      picked = await ImagePicker().pickVideo(
          source: ImageSource.gallery,
          maxDuration: const Duration(minutes: 3));
    } on PlatformException {
      return null;
    }
    if (picked == null) return null;
    // The clip goes up at 720p: the same clip reads the same and uploads in a
    // fraction of the time a raw recording takes.
    final shrunk = await VideoCompressor.shrinkTo720(picked.path);
    final bytes = shrunk ?? await picked.readAsBytes();
    if (bytes.length > DocumentPicker.maxVideoBytes) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(AppLocalizations.of(context).formCheckTooBig)));
      }
      return null;
    }
    final name = picked.name.isEmpty ? 'clip.mp4' : picked.name;
    final extension =
        name.contains('.') ? name.split('.').last.toLowerCase() : 'mp4';
    return ChatAttachment(
      name: name,
      bytes: bytes,
      mime: switch (extension) {
        'mov' => 'video/quicktime',
        'm4v' => 'video/x-m4v',
        _ => 'video/mp4',
      },
      type: 'video',
    );
  }

  Future<void> _attach() async {
    final cubit = widget.cubit;
    final l = AppLocalizations.of(context);
    if (cubit == null || cubit.state.isDemo) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.demoNothingSaved)));
      return;
    }
    final attachment = await (widget.pickImage ?? _chooseAttachment)();
    if (attachment == null || !mounted) return;
    final ok = await cubit.sendAttachment(attachment);
    if (!mounted) return;
    if (ok) {
      setState(() => _loadedAt = DateTime.now());
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.chatAttachmentFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cubit = widget.cubit;
    final demo = cubit == null || cubit.state.isDemo;
    if (cubit == null) return _body(l, demo, const ChatThreadState(isDemo: true));
    return BlocBuilder<ChatThreadCubit, ChatThreadState>(
      bloc: cubit,
      builder: (_, state) => _body(l, demo, state),
    );
  }

  Widget _body(AppLocalizations l, bool demo, ChatThreadState state) {
    final cubit = widget.cubit;
    final queued = state.queued;
    final typing = state.peerTyping;
    final uploading = state.uploading;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 34, 12, 10),
              child: Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ScriptText(widget.coachName ?? l.chatTitle,
                        style: AppTypography.screenTitle
                            .copyWith(fontSize: 22, height: 0.95)),
                  ),
                  if (demo) DemoBadge(text: l.demoBadge),
                ],
              ),
            ),
            // Live: no line at all, because a live screen needs no apology.
            // If the socket drops, the thread stays and the line comes back
            // saying when it was last read.
            if (!state.live)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  _loadedAt == null
                      ? l.chatNotLive
                      : l.chatLoadedAt(
                          '${_loadedAt!.hour.toString().padLeft(2, '0')}:'
                          '${_loadedAt!.minute.toString().padLeft(2, '0')}'),
                  style: AppTypography.caption
                      .copyWith(fontSize: 10.5, color: AppColors.textMuted),
                ),
              ),
            Expanded(
              child: state.failure != null
                  ? Center(
                      child: LoadErrorState(
                        // The server's own answer when it gave one: a refused
                        // chat is not a dead connection, and saying so sends him
                        // to his Wi-Fi for a problem that is not there.
                        title: _failureIsNetwork(state.failure!)
                            ? l.loadErrorTitle
                            : l.chatRefusedTitle,
                        message: _failureIsNetwork(state.failure!)
                            ? l.loadErrorBody
                            : _refusalText(state.failure),
                        retryLabel: l.retry,
                        onRetry: state.busy ? null : cubit!.load,
                      ),
                    )
                  : _messages.isEmpty
                      ? Center(
                          child: EmptyState(
                            icon: Icons.chat_bubble_outline_rounded,
                            title: l.chatEmptyTitle,
                            body: l.chatEmpty,
                          ),
                        )
                      // Anchored to the bottom like a real thread: the latest
                      // message sits just above the input, and a short
                      // conversation does not float at the top of an empty screen.
                      : ListView.separated(
                          reverse: true,
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          itemCount: _messages.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) => _bubble(
                              _messages[_messages.length - 1 - index],
                              showReceipts: !demo),
                        ),
            ),
            // Typing is presence, so it is only ever shown while the other
            // phone has the screen open.
            if (typing)
              Padding(
                padding: const EdgeInsets.only(bottom: 4, right: 20, left: 20),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceRaised,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ScriptText(l.chatTyping,
                        style: AppTypography.caption.copyWith(
                            fontSize: 11, color: AppColors.textSecondary)),
                  ),
                ),
              ),
            // A message that has not reached the server is counted here, with
            // the one tap that tries again. It never shows as sent.
            if (queued > 0)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                color: AppColors.surfaceRaised,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(l.chatQueued(queued),
                          style: AppTypography.caption.copyWith(
                              fontSize: 11.5, color: AppColors.textSecondary)),
                    ),
                    TextButton(
                      onPressed: () => cubit?.flushQueue(),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        foregroundColor: AppColors.red,
                      ),
                      child: Text(l.retry,
                          style: AppTypography.label.copyWith(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.hairline)),
              ),
              child: _recording
                  ? _recordingBar(l)
                  : Row(
                children: [
                  IconButton(
                    onPressed: uploading ? null : _attach,
                    tooltip: l.chatAttachPhoto,
                    icon: uploading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_photo_alternate_outlined,
                            size: 21, color: AppColors.textSecondary),
                  ),
                  // The one control this composer gained: hold the room, speak,
                  // then send or throw the note away.
                  IconButton(
                    onPressed: uploading ? null : _startRecording,
                    tooltip: l.chatRecordVoice,
                    icon: const Icon(Icons.mic_none_rounded,
                        size: 21, color: AppColors.textSecondary),
                  ),
                  Expanded(
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.field,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: TextField(
                        controller: _text,
                        // A thread that never loaded has nowhere to send to, so
                        // the field is off until it does instead of taking the
                        // words and failing quietly.
                        enabled: state.failure == null,
                        style: AppTypography.label.copyWith(fontSize: 14),
                        onChanged: (_) => cubit?.notifyTyping(),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: l.chatHint,
                          hintStyle: AppTypography.subtitle.copyWith(
                              fontSize: 13, color: AppColors.placeholder),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 46,
                    width: 84,
                    child: ElevatedButton(
                      onPressed: _sending || state.failure != null
                          ? null
                          : _send,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red,
                        disabledBackgroundColor: AppColors.surfaceRaised,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(l.chatSend,
                          style: AppTypography.label.copyWith(
                              fontSize: 13, fontWeight: FontWeight.w700)),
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

  /// What the composer turns into while a note is being recorded: the elapsed
  /// time, the fact that it is recording, a way to throw it away, and a way to
  /// send it. The text field is not shown, because nothing typed now would be
  /// part of the note.
  Widget _recordingBar(AppLocalizations l) {
    final atCap = _recordedSeconds >= _maxVoiceSeconds;
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration:
              const BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
        ),
        const SizedBox(width: 9),
        Text(_clockText(_recordedSeconds),
            style: AppTypography.label.copyWith(fontSize: 14)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
              atCap ? l.chatRecordingFull : l.chatRecording,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                  fontSize: 11, color: AppColors.textSecondary)),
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
            child: Text(l.chatCancel,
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
            decoration: BoxDecoration(
                color: AppColors.red, borderRadius: BorderRadius.circular(11)),
            child: const Icon(Icons.send_rounded, size: 17, color: Colors.white),
          ),
        ),
      ],
    );
  }

  /// True when the bubble is a picture, a clip or a note rather than words
  /// around a file name.
  bool _showsMedia(ChatMessage message) =>
      (message.hasAttachment || message.localBytes != null) &&
      (message.mediaUrl != null || message.localBytes != null) &&
      (message.isImage || message.isVideo || message.isAudio);

  /// A long press on a bubble offers the two kinds of delete: hide it from this
  /// side, or take it back from both. A message that never reached the server
  /// has nothing to delete, and a demo thread has no server to ask.
  Future<void> _showMessageMenu(ChatMessage message) async {
    final cubit = widget.cubit;
    if (cubit == null || cubit.state.isDemo) return;
    if (message.id.startsWith('pending-')) return;
    final l = AppLocalizations.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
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
                  size: 20, color: AppColors.textSecondary),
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
                      fontSize: 14, color: AppColors.textSecondary)),
              onTap: () => Navigator.of(sheet).pop('cancel'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null || choice == 'cancel') return;
    await cubit.deleteMessage(message, forEveryone: choice == 'everyone');
  }

  /// A message that was taken back from both sides: one quiet row where it was,
  /// because the conversation still needs to show that something was there.
  Widget _deletedBubble(ChatMessage message) {
    final l = AppLocalizations.of(context);
    return Align(
      alignment: message.fromMe
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.block, size: 14, color: AppColors.textSecondary),
            const SizedBox(width: 6),
            ScriptText(l.chatDeleted,
                style: AppTypography.caption.copyWith(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _bubble(ChatMessage message, {required bool showReceipts}) {
    if (message.isDeleted) return _deletedBubble(message);
    final mine = message.fromMe;
    final media = _showsMedia(message);
    return GestureDetector(
      onLongPress: () => _showMessageMenu(message),
      child: Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 280),
        // A photo or a clip is the bubble: no frame of padding on its sides or
        // above it, only the strip under it that the words and the tick sit in.
        padding:
            media ? EdgeInsets.zero : const EdgeInsets.fromLTRB(12, 9, 12, 9),
        clipBehavior: media ? Clip.antiAlias : Clip.none,
        decoration: BoxDecoration(
          color: mine ? AppColors.red : AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(14),
        ),
        // Contrast, measured rather than eyeballed: white on #E6171F is 4.66:1
        // and the incoming #DCDCDE on #232323 is 10.8:1, both at or above the
        // WCAG AA 4.5:1 for body text. The old grey on red was 1.70:1.
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.hasAttachment)
              media
                  // The tick rides on the picture when there are no words under
                  // it: a bubble-coloured strip under a clip is a red band that
                  // says nothing.
                  ? Stack(
                      children: [
                        _media(message),
                        if (mine && showReceipts && message.body.isEmpty)
                          PositionedDirectional(
                            bottom: 6,
                            end: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.black45,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: _tick(message.receipt),
                            ),
                          ),
                      ],
                    )
                  : _attachment(message),
            if (message.body.isNotEmpty)
              Container(
                // Under a picture the words sit on the same dark strip whatever
                // the bubble is: a caption is never a band of the sender's colour.
                color: media ? AppColors.surfaceRaised : null,
                padding: media
                    ? const EdgeInsets.fromLTRB(12, 7, 12, 9)
                    : EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ScriptText(message.body,
                        style: AppTypography.subtitle.copyWith(
                          fontSize: 13,
                          height: 1.4,
                          color: media || !mine
                              ? const Color(0xFFDCDCDE)
                              : Colors.white,
                        )),
                    // The sender's tick reads the row's own timestamps, so it can
                    // only say what actually happened to that message. Demo
                    // bubbles carry no tick at all: nothing was sent, so there is
                    // nothing to report.
                    if (mine && showReceipts) ...[
                      const SizedBox(height: 3),
                      _tick(message.receipt),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
      ),
    );
  }

  /// The picture or the clip itself, edge to edge in the bubble.
  Widget _media(ChatMessage message) {
    final l = AppLocalizations.of(context);
    final local = message.localBytes;
    if (message.isAudio) {
      // The note the user just recorded is on screen while it uploads, timed by
      // the recorder; the one that came back from the server plays.
      if (local != null) {
        return _pendingNote(message, l);
      }
      return _VoiceNote(
        url: message.mediaUrl!,
        mine: message.fromMe,
        label: l.chatVoiceNote,
        knownSeconds: message.attachmentDurationS,
        unavailable: l.chatVoiceUnavailable,
      );
    }
    if (local != null) {
      // The file the user just picked, drawn from its own bytes: the picture is
      // on screen while the upload is still running.
      final progress = widget.cubit?.state.progressFor(message.clientToken);
      if (message.isImage) {
        return Stack(
          children: [
            Image.memory(local, width: 240, fit: BoxFit.cover),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _uploadBar(progress, mine: message.fromMe),
            ),
          ],
        );
      }
      return SizedBox(
        width: 240,
        height: 140,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 34),
            Icon(Icons.videocam_outlined,
                size: 22, color: message.fromMe ? Colors.white : const Color(0xFFDCDCDE)),
            const SizedBox(height: 8),
            Text(
              l.chatSendingClip,
              style: AppTypography.caption.copyWith(
                  fontSize: 11, color: message.fromMe ? Colors.white : const Color(0xFFDCDCDE)),
            ),
            const Spacer(),
            _uploadBar(progress, mine: message.fromMe),
          ],
        ),
      );
    }
    final url = message.mediaUrl!;
    if (message.isImage) {
      // A picture in a thread is read more than once, so it is kept on the
      // phone instead of fetched again on every rebuild.
      return CachedNetworkImage(
        imageUrl: url,
        width: 240,
        fit: BoxFit.cover,
        memCacheWidth: 480,
        placeholder: (_, __) => const SizedBox(width: 240, height: 140),
        errorWidget: (_, __, ___) => SizedBox(
          width: 240,
          height: 140,
          child: Center(
              child: _fileRow(
                  l.chatImageUnavailable, Icons.broken_image_outlined,
                  mine: message.fromMe)),
        ),
      );
    }
    return _ClipBubble(url: url, mine: message.fromMe);
  }

  /// A file that has no picture to show, and a picture that failed to load: a
  /// named row, because what was sent still has to be readable.
  Widget _attachment(ChatMessage message) {
    final l = AppLocalizations.of(context);
    if (message.isImage) {
      return _fileRow(l.chatImageUnavailable, Icons.broken_image_outlined,
          mine: message.fromMe);
    }
    if (message.isVideo) {
      return _fileRow(l.chatVideoUnavailable, Icons.videocam_outlined,
          mine: message.fromMe);
    }
    return _fileRow(message.attachmentName ?? message.body,
        Icons.attach_file, mine: message.fromMe);
  }

  /// The note on its way up: the length it recorded and how much of it has
  /// gone. It is a row and not a player because there is nothing to play yet.
  Widget _pendingNote(ChatMessage message, AppLocalizations l) {
    final mine = message.fromMe;
    final ink = mine ? Colors.white : const Color(0xFFDCDCDE);
    final progress = widget.cubit?.state.progressFor(message.clientToken);
    return SizedBox(
      width: 210,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
            child: Row(
              children: [
                Icon(Icons.mic_none_rounded, size: 18, color: ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${l.chatVoiceNote} · ${_clockText(message.attachmentDurationS ?? 0)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(fontSize: 11, color: ink),
                  ),
                ),
              ],
            ),
          ),
          _uploadBar(progress, mine: mine),
        ],
      ),
    );
  }

  /// How much of the file has gone up: a bar and the number, never a spinner
  /// that cannot say whether the upload is moving at all.
  Widget _uploadBar(double? progress, {required bool mine}) {
    final value = progress ?? 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 3,
                backgroundColor:
                    (mine ? Colors.white : Colors.black).withValues(alpha: 0.25),
                valueColor: AlwaysStoppedAnimation<Color>(
                    mine ? Colors.white : AppColors.red),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text('${(value * 100).round()}%',
              style: AppTypography.caption.copyWith(
                  fontSize: 10,
                  color: mine ? Colors.white : const Color(0xFFDCDCDE))),
        ],
      ),
    );
  }

  Widget _fileRow(String name, IconData icon, {required bool mine}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: ScriptText(name,
              style: AppTypography.caption.copyWith(
                fontSize: 12,
                color: mine ? Colors.white : const Color(0xFFDCDCDE),
              )),
        ),
        const SizedBox(width: 6),
        Icon(icon,
            size: 16, color: mine ? Colors.white : const Color(0xFFDCDCDE)),
      ],
    );
  }

  /// Sent, delivered, read, or not sent at all. A queued message shows a clock,
  /// never a tick, because it has not reached the server.
  Widget _tick(MessageReceipt receipt) {
    final l = AppLocalizations.of(context);
    final (icon, color, label) = switch (receipt) {
      MessageReceipt.failed => (
          Icons.schedule,
          Colors.white70,
          l.receiptNotSent
        ),
      MessageReceipt.sent => (Icons.check, Colors.white70, l.receiptSent),
      MessageReceipt.delivered => (
          Icons.done_all,
          Colors.white70,
          l.receiptDelivered
        ),
      MessageReceipt.read => (
          Icons.done_all,
          AppColors.greenBright,
          l.receiptRead
        ),
    };
    return Semantics(
      label: label,
      child: Icon(icon, size: 13, color: color),
    );
  }
}

/// With no backend: a short exchange so the layout is reviewable, labelled demo.
final _demoMessages = [
  ChatMessage(
    id: 'demo-1',
    body: 'Ready for tomorrow? Push day, four sets on the bench.',
    sentAt: DateTime(2026, 12, 13, 18, 4),
    fromMe: false,
  ),
  ChatMessage(
    id: 'demo-2',
    body: 'Ready. Same weight as last week?',
    sentAt: DateTime(2026, 12, 13, 18, 9),
    fromMe: true,
  ),
  ChatMessage(
    id: 'demo-3',
    body: 'No, add 2.5kg. And if your back starts to ache, drop back down.',
    sentAt: DateTime(2026, 12, 13, 18, 12),
    fromMe: false,
  ),
  ChatMessage(
    id: 'demo-4',
    body: 'Got it. Legs stay as they are?',
    sentAt: DateTime(2026, 12, 13, 18, 15),
    fromMe: true,
  ),
  ChatMessage(
    id: 'demo-5',
    body:
        'Same, but go a little deeper on the squat and rest two minutes between sets.',
    sentAt: DateTime(2026, 12, 13, 18, 18),
    fromMe: false,
  ),
  ChatMessage(
    id: 'demo-6',
    body: 'I will try to sleep early tonight so I wake up fresh.',
    sentAt: DateTime(2026, 12, 13, 18, 22),
    fromMe: true,
  ),
  ChatMessage(
    id: 'demo-7',
    body:
        'That is the most important thing. Water too - two litres a day at least.',
    sentAt: DateTime(2026, 12, 13, 18, 24),
    fromMe: false,
  ),
  ChatMessage(
    id: 'demo-8',
    body: 'Will do, coach. See you tomorrow.',
    sentAt: DateTime(2026, 12, 13, 18, 26),
    fromMe: true,
  ),
];

/// A clip in the thread: the first frame as its own picture, a play badge on
/// it, and a tap that opens it in a player. A clip that will not decode keeps
/// the badge and the tap, so it is never a file name in a bubble.
class _ClipBubble extends StatefulWidget {
  const _ClipBubble({required this.url, required this.mine});

  final String url;
  final bool mine;

  @override
  State<_ClipBubble> createState() => _ClipBubbleState();
}

class _ClipBubbleState extends State<_ClipBubble> {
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
            builder: (_) => _ClipPage(url: widget.url))),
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
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 3),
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
class _ClipPage extends StatefulWidget {
  const _ClipPage({required this.url});

  final String url;

  @override
  State<_ClipPage> createState() => _ClipPageState();
}

class _ClipPageState extends State<_ClipPage> {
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
class _VoiceNote extends StatefulWidget {
  const _VoiceNote({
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
  State<_VoiceNote> createState() => _VoiceNoteState();
}

class _VoiceNoteState extends State<_VoiceNote> {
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
        (widget.knownSeconds == null ? null : Duration(seconds: widget.knownSeconds!));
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
                  style: AppTypography.caption.copyWith(
                      fontSize: 10, color: accent)),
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
                  color: accent.withValues(alpha: 0.16), shape: BoxShape.circle),
              child: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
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
                      color: widget.mine ? Colors.white70 : AppColors.textSecondary,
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
