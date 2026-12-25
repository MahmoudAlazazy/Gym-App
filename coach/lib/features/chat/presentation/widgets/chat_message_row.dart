import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/chat_message.dart';
import 'chat_voice_note.dart';

/// One message in a thread: the sender's name, the words, and the picture, note
/// or clip that came with them.
///
/// It was a method on the 770-line thread screen, which meant a change to a
/// bubble could touch the composer and the scroll. It takes what it draws and
/// one callback for the long press; the screen keeps the menu.
class ChatMessageRow extends StatelessWidget {
  const ChatMessageRow({
    super.key,
    required this.message,
    required this.senderName,
    required this.onLongPress,
  });

  final ChatMessage message;

  /// The client's name over his own bubbles, already resolved by the screen.
  final String senderName;
  final VoidCallback onLongPress;

  Widget _deleted(AppLocalizations l) => Padding(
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final message = this.message;
    if (message.isDeleted) return _deleted(l);
    final mine = message.fromMe;
    final label = mine ? '${l.chatYou} · ${DateLabels.time(message.sentAt)}' : senderName;
    final border = BorderSide(color: mine ? AppColors.red : const Color(0xFF3A3A3D), width: 2);
    final radius = mine
        ? const BorderRadiusDirectional.horizontal(start: Radius.circular(12))
        : const BorderRadiusDirectional.horizontal(end: Radius.circular(12));
    return GestureDetector(
      onLongPress: onLongPress,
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
                  ChatVoiceNote(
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
}
