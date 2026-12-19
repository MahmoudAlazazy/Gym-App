import 'package:flutter/material.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/services/photo_picker.dart';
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
  final ChatThreadController? controller;

  @override
  State<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<ChatThreadScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  ChatThreadController? _controller;
  bool _sending = false;
  bool _landedOnNewest = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final controller = widget.controller ??
        ChatThreadController(
          AppScope.of(context).chat,
          clientId: widget.clientId,
          clientName: widget.clientName,
        );
    _controller = controller;
    controller.load();
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller?.dispose();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    final ok = await _controller?.send(body) ?? false;
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) {
      _text.clear();
      _scrollToEnd();
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: ScriptText(l.chatFailed)));
    }
  }

  /// Picks a picture, uploads it, and sends it. Nothing is sent when the pick
  /// is cancelled or the upload fails: the thread says what happened instead of
  /// showing a message that points at nothing.
  Future<void> _sendPhoto() async {
    if (_sending) return;
    final l = AppLocalizations.of(context);
    final PickedPhoto? photo = await PhotoPickerService.pick();
    if (photo == null || !mounted) return;
    setState(() => _sending = true);
    final ok = await _controller?.sendPhoto(photo.bytes, photo.extension) ?? false;
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) {
      _scrollToEnd();
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: ScriptText(l.chatAttachFailed)));
    }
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
    final controller = _controller;
    if (controller == null) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => _body(context, controller),
    );
  }

  Widget _body(BuildContext context, ChatThreadController controller) {
    final l = AppLocalizations.of(context);
    final messages = controller.messages;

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
              child: controller.hasFailed && messages.isEmpty
                  ? Center(
                      child: LoadErrorState(
                        title: l.loadErrorTitle,
                        message: l.loadErrorBody,
                        retryLabel: l.retry,
                        onRetry: controller.busy ? null : controller.load,
                      ),
                    )
                  : messages.isEmpty
                      ? Center(
                          child: EmptyState(
                            icon: Icons.chat_bubble_outline_rounded,
                            title: l.chatEmptyThread,
                          ),
                        )
                      : ListView(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          children: _timeline(l, messages),
                        ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.hairline)),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _sending ? null : _sendPhoto,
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
                    onTap: _sending ? null : _send,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 46,
                      width: 46,
                      decoration: BoxDecoration(
                        color: _sending ? AppColors.surfaceRaised : AppColors.red,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: _sending
                          ? const Center(
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 18, color: Colors.white),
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
  List<Widget> _timeline(AppLocalizations l, List<ChatMessage> messages) {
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
    return rows;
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

  Widget _message(AppLocalizations l, ChatMessage message) {
    final mine = message.fromMe;
    final label = mine ? '${l.chatYou} · ${DateLabels.time(message.sentAt)}' : _firstName(l);
    final border = BorderSide(color: mine ? AppColors.red : const Color(0xFF3A3A3D), width: 2);
    final radius = mine
        ? const BorderRadiusDirectional.horizontal(start: Radius.circular(12))
        : const BorderRadiusDirectional.horizontal(end: Radius.circular(12));
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          ScriptText(
            label,
            style: AppTypography.caption.copyWith(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: mine ? const Color(0xFFFF5A60) : AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            constraints: const BoxConstraints(maxWidth: 300),
            decoration: BoxDecoration(
              color: mine ? const Color(0x1AE6171F) : const Color(0xFF141414),
              borderRadius: radius,
              border: BorderDirectional(
                top: BorderSide(color: mine ? const Color(0x4DE6171F) : AppColors.hairline),
                bottom: BorderSide(color: mine ? const Color(0x4DE6171F) : AppColors.hairline),
                start: mine ? BorderSide.none : border,
                end: mine ? border : BorderSide.none,
              ),
            ),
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
                    child: Image.network(
                      message.attachmentUrl!,
                      width: 240,
                      height: 180,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) => Container(
                        width: 240,
                        height: 180,
                        color: AppColors.surfaceAlt,
                        child: const Icon(Icons.image_not_supported_outlined, size: 16, color: AppColors.textDim),
                      ),
                    ),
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
        ],
      ),
    );
  }

  String _firstName(AppLocalizations l) {
    final name = widget.clientName.trim();
    if (name.isEmpty) return l.clientNoName;
    return name.split(' ').first;
  }

  Widget _avatar(AppLocalizations l) {
    final fallback = UserAvatar(name: widget.clientName.isEmpty ? l.clientNoName : widget.clientName, size: 36);
    final url = widget.avatarUrl;
    if (url == null || url.isEmpty) return fallback;
    return ClipOval(
      child: Image.network(
        url,
        width: 36,
        height: 36,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => fallback,
      ),
    );
  }
}
