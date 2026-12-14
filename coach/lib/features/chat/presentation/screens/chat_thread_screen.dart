import 'package:flutter/material.dart';

import '../../../../core/di/app_scope.dart';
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
                  UserAvatar(name: widget.clientName, photoUrl: widget.avatarUrl, size: 36),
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
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: controller.live ? AppColors.green : AppColors.textDim,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: ScriptText(
                                controller.live
                                    ? l.chatTitle
                                    : l.chatNotLive(DateLabels.time(
                                        controller.loadedAt ?? DateTime.now())),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption.copyWith(fontSize: 10),
                              ),
                            ),
                          ],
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
                      : ListView.separated(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                          itemCount: messages.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) => _bubble(
                            l,
                            messages[index],
                            isLastMine: index == messages.length - 1 && messages[index].fromMe,
                          ),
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
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 46,
                    width: 82,
                    child: ElevatedButton(
                      onPressed: _sending ? null : _send,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red,
                        disabledBackgroundColor: AppColors.surfaceRaised,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: ScriptText(l.chatSend,
                          style: AppTypography.label
                              .copyWith(fontSize: 13, fontWeight: FontWeight.w700)),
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

  Widget _bubble(AppLocalizations l, ChatMessage message, {required bool isLastMine}) {
    final mine = message.fromMe;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Column(
        crossAxisAlignment:
            mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            constraints: const BoxConstraints(maxWidth: 280),
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
            decoration: BoxDecoration(
              color: mine ? AppColors.red : AppColors.surfaceRaised,
              borderRadius: BorderRadius.circular(14),
            ),
            child: ScriptText(
              message.body,
              style: AppTypography.subtitle.copyWith(
                fontSize: 13,
                height: 1.45,
                color: mine ? Colors.white : const Color(0xFFDCDCDE),
              ),
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScriptText(DateLabels.time(message.sentAt),
                  style: AppTypography.caption.copyWith(fontSize: 9)),
              if (mine && message.read) ...[
                const SizedBox(width: 6),
                const Icon(Icons.done_all_rounded, size: 12, color: AppColors.green),
                const SizedBox(width: 3),
                ScriptText(l.readReceipt,
                    style: AppTypography.caption.copyWith(fontSize: 9, color: AppColors.green)),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
