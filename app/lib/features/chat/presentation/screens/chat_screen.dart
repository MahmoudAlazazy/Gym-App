import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/services/document_picker.dart';
import '../../../../core/services/media_shrink.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/demo_badge.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/entities/chat_attachment.dart';
import '../../domain/entities/chat_message.dart';
import '../chat_controller.dart';

/// The client's thread with his coach, from `chat_messages`.
///
/// Sending is real: the field clears only after the insert returns, and a failed
/// send keeps the words, says why, and offers the retry. In demo mode nothing is
/// sent and the badge says so, because a bubble that looks sent but never left
/// is the worst of both.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    this.controller,
    this.coachName,
    this.onCheckInMeal,
    this.pickImage,
  });

  final ChatController? controller;
  final String? coachName;

  /// Opens the meal check-in from the conversation. Null when the screen is
  /// shown without a way to log a meal.
  final VoidCallback? onCheckInMeal;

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

  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    if (controller != null && !controller.isDemo) {
      controller.load().then((_) {
        if (mounted) setState(() => _loadedAt = DateTime.now());
      });
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  List<ChatMessage> get _messages =>
      widget.controller?.messages ?? _demoMessages;

  /// True when the read never reached the server. Anything else came back with
  /// an answer, and the answer is what the client needs to read.
  bool _failureIsNetwork(Object failure) =>
      failure is AppException &&
      (failure.isNetwork || failure.code == 'timeout');

  /// What the server actually said, when it said anything.
  String _refusalText(Object? failure) =>
      failure is AppException ? failure.message : '$failure';

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    final controller = widget.controller;
    setState(() => _sending = true);
    if (controller == null || controller.isDemo) {
      // Demo: nothing leaves the phone.
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).demoNothingSaved)),
      );
      return;
    }
    final ok = await controller.send(body);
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
    final bytes = await picked.readAsBytes();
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
    final controller = widget.controller;
    final l = AppLocalizations.of(context);
    if (controller == null || controller.isDemo) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.demoNothingSaved)));
      return;
    }
    final attachment = await (widget.pickImage ?? _chooseAttachment)();
    if (attachment == null || !mounted) return;
    final ok = await controller.sendAttachment(attachment);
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
    final controller = widget.controller;
    final demo = controller == null || controller.isDemo;
    if (controller == null) return _body(l, demo);
    return AnimatedBuilder(
        animation: controller, builder: (_, __) => _body(l, demo));
  }

  Widget _body(AppLocalizations l, bool demo) {
    final controller = widget.controller;
    final queued = controller?.queued ?? 0;
    final typing = controller?.peerTyping ?? false;
    final uploading = controller?.uploading ?? false;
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
                  if (widget.onCheckInMeal != null)
                    IconButton(
                      onPressed: widget.onCheckInMeal,
                      tooltip: l.mealCheckIn,
                      icon: const Icon(Icons.restaurant_outlined,
                          size: 21, color: AppColors.textSecondary),
                    ),
                  if (demo) DemoBadge(text: l.demoBadge),
                ],
              ),
            ),
            // Live: no line at all, because a live screen needs no apology.
            // If the socket drops, the thread stays and the line comes back
            // saying when it was last read.
            if (!(controller?.live ?? false))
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
              child: controller?.failure != null
                  ? Center(
                      child: LoadErrorState(
                        // The server's own answer when it gave one: a refused
                        // chat is not a dead connection, and saying so sends him
                        // to his Wi-Fi for a problem that is not there.
                        title: _failureIsNetwork(controller!.failure!)
                            ? l.loadErrorTitle
                            : l.chatRefusedTitle,
                        message: _failureIsNetwork(controller.failure!)
                            ? l.loadErrorBody
                            : _refusalText(controller.failure),
                        retryLabel: l.retry,
                        onRetry: controller.busy ? null : controller.load,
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
                      onPressed: () => controller?.flushQueue(),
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
              child: Row(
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
                        enabled: controller?.failure == null,
                        style: AppTypography.label.copyWith(fontSize: 14),
                        onChanged: (_) => controller?.notifyTyping(),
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
                      onPressed: _sending || controller?.failure != null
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

  Widget _bubble(ChatMessage message, {required bool showReceipts}) {
    final mine = message.fromMe;
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 280),
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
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
            if (message.hasAttachment) ...[
              _attachment(message),
              if (message.body.isNotEmpty) const SizedBox(height: 6),
            ],
            if (message.body.isNotEmpty)
              ScriptText(message.body,
                  style: AppTypography.subtitle.copyWith(
                    fontSize: 13,
                    height: 1.4,
                    color: mine ? Colors.white : const Color(0xFFDCDCDE),
                  )),
            // The sender's tick reads the row's own timestamps, so it can only
            // say what actually happened to that message. Demo bubbles carry no
            // tick at all: nothing was sent, so there is nothing to report.
            if (mine && showReceipts) ...[
              const SizedBox(height: 3),
              _tick(message.receipt),
            ],
          ],
        ),
      ),
    );
  }

  /// A picture when the file can be shown, and a named row when it cannot: an
  /// attachment that failed to load still has to say what was sent.
  Widget _attachment(ChatMessage message) {
    final l = AppLocalizations.of(context);
    final url = message.mediaUrl;
    if (message.isImage && url != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          url,
          width: 220,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fileRow(
              l.chatImageUnavailable, Icons.broken_image_outlined,
              mine: message.fromMe),
        ),
      );
    }
    return _fileRow(
      message.attachmentName ?? message.body,
      message.isImage ? Icons.image_outlined : Icons.attach_file,
      mine: message.fromMe,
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
