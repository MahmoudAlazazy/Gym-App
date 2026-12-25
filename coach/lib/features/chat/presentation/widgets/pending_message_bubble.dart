import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../pending_message.dart';

/// The bubble for a message that has left the composer but not the phone yet:
/// the picture it carries, and whether it is still going or already failed.
String clockText(int? seconds) {
  if (seconds == null) return '--:--';
  final m = (seconds ~/ 60).toString().padLeft(2, '0');
  final s = (seconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

class PendingMessageBubble extends StatelessWidget {
  const PendingMessageBubble({super.key, required this.local, this.onRetry});

  final PendingMessage local;

  /// What a failed send offers: the coach's tap to try it again.
  final void Function(PendingMessage local)? onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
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
                    cacheWidth:
                        (220 * MediaQuery.of(context).devicePixelRatio).round(),
                  ),
                )
              else if (local.isAudio)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.mic_rounded, size: 16, color: Colors.white70),
                    const SizedBox(width: 8),
                    ScriptText(
                      '${l.chatVoiceNote} · ${clockText(local.seconds)}',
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
                    onTap: () => onRetry?.call(local),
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
}
