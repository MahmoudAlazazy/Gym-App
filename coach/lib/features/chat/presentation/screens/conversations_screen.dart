import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/chat_message.dart';
import '../chat_controllers.dart';
import 'chat_thread_screen.dart';

/// The coach's inbox, one row per client: their photo, the last word, when it
/// arrived, and how many of their messages he has not opened yet.
///
/// Nothing on the row claims a presence the API does not send: there is no
/// online state in the data, so the row carries the time of the last message
/// instead of a green dot that would only be decoration.
class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key, this.controller, this.demo = false});

  final ConversationsController? controller;
  final bool demo;

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null) return _body(context, null);
    return AnimatedBuilder(animation: controller, builder: (_, __) => _body(context, controller));
  }

  Widget _body(BuildContext context, ConversationsController? controller) {
    final l = AppLocalizations.of(context);
    final all = controller?.conversations ?? const <Conversation>[];
    final unread = controller?.unreadTotal ?? 0;
    final query = _query.trim().toLowerCase();
    final conversations = query.isEmpty
        ? all
        : all
            .where((row) =>
                row.name.toLowerCase().contains(query) || (row.lastBody ?? '').toLowerCase().contains(query))
            .toList(growable: false);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.chatTitle, style: AppTypography.title.copyWith(fontSize: 26, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 5),
                        ScriptText(
                          '${l.chatConversationsCount(all.length)} · ${l.chatUnreadCount(unread)}',
                          style: AppTypography.caption.copyWith(fontSize: 11, color: AppColors.textDim),
                        ),
                      ],
                    ),
                  ),
                  if (widget.demo)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceRaised,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('DEMO',
                          style: AppTypography.caption
                              .copyWith(fontSize: 9, color: AppColors.textMuted, fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Container(
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: TextField(
                  controller: _search,
                  onChanged: (value) => setState(() => _query = value),
                  style: AppTypography.caption.copyWith(fontSize: 12),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l.chatSearchHint,
                    hintStyle: AppTypography.caption.copyWith(fontSize: 11.5, color: AppColors.textDim),
                    prefixIcon: const Icon(Icons.search_rounded, size: 17, color: AppColors.textDim),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  Container(width: 3, height: 13, color: AppColors.red),
                  const SizedBox(width: 7),
                  Text(l.chatConversations, style: AppTypography.sectionTitle.copyWith(fontSize: 12.5)),
                ],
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
          onRetry: (controller?.busy ?? false) ? null : () => controller?.load(),
        ),
      );
    }
    if ((controller?.conversations ?? const <Conversation>[]).isEmpty) {
      return Center(
        child: EmptyState(icon: Icons.forum_outlined, title: l.chatTitle, body: l.conversationsEmpty),
      );
    }
    if (conversations.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: ScriptText(
            l.chatNoMatch,
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.textDim),
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      itemCount: conversations.length,
      separatorBuilder: (_, __) => const Divider(height: 1, thickness: 1, color: AppColors.hairline),
      itemBuilder: (context, index) => _row(context, l, controller, conversations[index]),
    );
  }

  /// A body that is only a file name is a photo the client sent, not a word.
  bool _isPhoto(String body) {
    final lower = body.toLowerCase();
    return lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.png') || lower.endsWith('.webp');
  }

  Widget _row(BuildContext context, AppLocalizations l, ConversationsController? controller, Conversation conversation) {
    final unread = conversation.unread > 0;
    final body = conversation.lastBody;
    final preview = body == null
        ? l.noMessagesYet
        : (_isPhoto(body) ? '${l.chatPhoto} · $body' : '${conversation.mineLast ? l.youPrefix : ''}$body');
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
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            _photo(l, conversation),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: ScriptText(
                          conversation.name.isEmpty ? l.clientNoName : conversation.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.title.copyWith(fontSize: 13.5),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (conversation.lastAt != null)
                        ScriptText(_stamp(conversation.lastAt!),
                            style: AppTypography.caption.copyWith(fontSize: 10, color: AppColors.textDim)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: ScriptText(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            fontSize: 11.5,
                            color: body == null ? AppColors.textDim : AppColors.textSecondary,
                          ),
                        ),
                      ),
                      if (unread) ...[
                        const SizedBox(width: 8),
                        Container(
                          constraints: const BoxConstraints(minWidth: 20),
                          height: 20,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(10)),
                          alignment: Alignment.center,
                          child: Text(
                            '${conversation.unread}',
                            style: const TextStyle(
                                fontFamily: 'Inter', fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A message from today carries its time; an older one carries its day, so a
  /// row from last week cannot read as if it arrived this morning.
  String _stamp(DateTime at) {
    final now = DateTime.now();
    final sameDay = at.year == now.year && at.month == now.month && at.day == now.day;
    return sameDay ? DateLabels.time(at) : DateLabels.short(AppLocalizations.of(context), at);
  }

  /// The client's own photo. The initial is only the fallback for a row with no
  /// picture, never the way a client is drawn by default.
  Widget _photo(AppLocalizations l, Conversation conversation) {
    final fallback = UserAvatar(name: conversation.name.isEmpty ? l.clientNoName : conversation.name, size: 48);
    final url = conversation.avatarUrl;
    if (url == null || url.isEmpty) return fallback;
    return ClipOval(
      child: Image.network(
        url,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => fallback,
      ),
    );
  }
}
