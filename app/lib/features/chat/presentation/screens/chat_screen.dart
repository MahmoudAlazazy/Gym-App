import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/chat_body_parts.dart';
import 'package:flutter/services.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/services/document_picker.dart';
import '../../../../core/services/video_compressor.dart';
import '../../../../core/services/media_shrink.dart';
import '../../../../core/services/voice_recorder.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/entities/chat_attachment.dart';
import '../../domain/entities/chat_message.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../chat_thread_cubit.dart';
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

  List<ChatMessage> get _messages =>
      widget.cubit?.state.messages ?? _demoMessages;

  /// True when the read never reached the server. Anything else came back with
  /// an answer, and the answer is what the client needs to read.
  bool _failureIsNetwork(AppFailure failure) => failure.isNetwork;

  /// What the server actually said, when it said anything.
  String _refusalText(AppFailure? failure) => failure?.message ?? '';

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
          source: ImageSource.gallery, maxDuration: const Duration(minutes: 3));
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
    if (cubit == null)
      return _body(l, demo, const ChatThreadState(isDemo: true));
    return BlocBuilder<ChatThreadCubit, ChatThreadState>(
      bloc: cubit,
      builder: (_, state) => _body(l, demo, state),
    );
  }

  Widget _body(AppLocalizations l, bool demo, ChatThreadState state) {
    final cubit = widget.cubit;
    final queued = state.queued;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            ChatHeader(
              title: widget.coachName ?? l.chatTitle,
              onBack: () => Navigator.of(context).maybePop(),
              // Live: no line at all, because a live screen needs no apology.
              // If the socket drops, the thread stays and the line comes back
              // saying when it was last read.
              statusLine: state.live
                  ? null
                  : _loadedAt == null
                      ? l.chatNotLive
                      : l.chatLoadedAt(
                          '${_loadedAt!.hour.toString().padLeft(2, '0')}:'
                          '${_loadedAt!.minute.toString().padLeft(2, '0')}'),
            ),
            Expanded(
              child: ChatThreadArea(
                l: l,
                messages: _messages,
                showReceipts: !demo,
                failed: state.failure != null,
                failureTitle: _failureIsNetwork(state.failure!)
                    ? l.loadErrorTitle
                    : l.chatRefusedTitle,
                failureMessage: _failureIsNetwork(state.failure!)
                    ? l.loadErrorBody
                    : _refusalText(state.failure),
                onRetry: state.busy ? null : cubit?.load,
                progressFor: (token) => cubit?.state.progressFor(token),
                onMenu: _showMessageMenu,
                onLoadOlder: () => cubit?.loadOlder(),
              ),
            ),
            // Typing is presence, so it is only ever shown while the other
            // phone has the screen open.
            if (state.peerTyping) ChatTypingLine(l: l),
            if (queued > 0)
              ChatQueuedBar(
                l: l,
                queued: queued,
                onRetry: () => cubit?.flushQueue(),
              ),
            ChatComposer(
              l: l,
              text: _text,
              uploading: state.uploading,
              enabled: state.failure == null,
              canSend: !_sending && state.failure == null,
              recording: _recording,
              recordedSeconds: _recordedSeconds,
              maxVoiceSeconds: _maxVoiceSeconds,
              onAttach: _attach,
              onStartRecording: _startRecording,
              onCancelRecording: _cancelRecording,
              onSendRecording: _sendRecording,
              onChanged: (_) => cubit?.notifyTyping(),
              onSend: _send,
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
                leading: const Icon(Icons.delete_outline,
                    size: 20, color: AppColors.red),
                title: ScriptText(l.chatDeleteForEveryone,
                    style: AppTypography.label
                        .copyWith(fontSize: 14, color: AppColors.red)),
                onTap: () => Navigator.of(sheet).pop('everyone'),
              ),
            ListTile(
              title: ScriptText(l.chatCancel,
                  style: AppTypography.label
                      .copyWith(fontSize: 14, color: AppColors.textSecondary)),
              onTap: () => Navigator.of(sheet).pop('cancel'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null || choice == 'cancel') return;
    await cubit.deleteMessage(message, forEveryone: choice == 'everyone');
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
