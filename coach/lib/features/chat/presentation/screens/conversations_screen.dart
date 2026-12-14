import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_header.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/chat_message.dart';
import '../chat_controllers.dart';
import 'chat_thread_screen.dart';

/// The coach's inbox: one row per client, the last word, and how many of his
/// messages are still unanswered.
class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({super.key, this.controller, this.demo = false});

  final ConversationsController? controller;
  final bool demo;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    if (controller == null) return _body(context, null);
    return AnimatedBuilder(animation: controller, builder: (_, __) => _body(context, controller));
  }

  Widget _body(BuildContext context, ConversationsController? controller) {
    final l = AppLocalizations.of(context);
    final conversations = controller?.conversations ?? const <Conversation>[];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: CoachHeader(
                eyebrow: l.navChat,
                title: l.chatTitle,
                demo: demo,
                trailing: (controller?.unreadTotal ?? 0) > 0
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.red,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: ScriptText('${controller!.unreadTotal}',
                            style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                      )
                    : null,
              ),
            ),
            Expanded(child: _content(context, l, controller, conversations)),
          ],
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    AppLocalizations l,
    ConversationsController? controller,
    List<Conversation> conversations,
  ) {
    if (controller?.hasFailed ?? false) {
      return Center(
        child: LoadErrorState(
          title: l.loadErrorTitle,
          message: l.loadErrorBody,
          retryLabel: l.retry,
          onRetry: controller?.busy ?? false ? null : () => controller?.load(),
        ),
      );
    }
    if (conversations.isEmpty) {
      return Center(
        child: EmptyState(
          icon: Icons.forum_outlined,
          title: l.chatTitle,
          body: l.conversationsEmpty,
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: conversations.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) => _row(context, l, conversations[index]),
    );
  }

  Widget _row(BuildContext context, AppLocalizations l, Conversation conversation) {
    final unread = conversation.unread > 0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ChatThreadScreen(
              clientId: conversation.clientId,
              clientName: conversation.name,
              avatarUrl: conversation.avatarUrl,
            ),
          ),
        );
        await controller?.load();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
        decoration: BoxDecoration(
          color: unread ? const Color(0xFF141011) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: unread ? const Color(0x44E6171F) : AppColors.hairline),
        ),
        child: Row(
          children: [
            UserAvatar(name: conversation.name, photoUrl: conversation.avatarUrl, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(
                    conversation.name.isEmpty ? l.clientNoName : conversation.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title.copyWith(fontSize: 14.5),
                  ),
                  const SizedBox(height: 3),
                  ScriptText(
                    conversation.lastBody == null
                        ? l.noMessagesYet
                        : '${conversation.mineLast ? l.youPrefix : ''}${conversation.lastBody!}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.subtitle.copyWith(
                      fontSize: 12,
                      color: conversation.lastBody == null
                          ? AppColors.textDim
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (conversation.lastAt != null)
                  ScriptText(DateLabels.time(conversation.lastAt!),
                      style: AppTypography.caption.copyWith(fontSize: 10)),
                if (unread) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.red,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('${conversation.unread}',
                        style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
