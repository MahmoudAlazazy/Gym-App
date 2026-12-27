import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../chat_format.dart';

class ChatRecordingBar extends StatelessWidget {
  const ChatRecordingBar({
    super.key,
    required this.seconds,
    required this.maxSeconds,
    required this.onCancel,
    required this.onSend,
  });

  final int seconds;
  final int maxSeconds;
  final VoidCallback onCancel;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final atCap = seconds >= maxSeconds;
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration:
              const BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
        ),
        const SizedBox(width: 9),
        Text(chatClockText(seconds),
            style: AppTypography.label.copyWith(fontSize: 14)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(atCap ? l.chatRecordingFull : l.chatRecording,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption
                  .copyWith(fontSize: 11, color: AppColors.textSecondary)),
        ),
        GestureDetector(
          onTap: onCancel,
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
          onTap: onSend,
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: 40,
            width: 46,
            decoration: BoxDecoration(
                color: AppColors.red, borderRadius: BorderRadius.circular(11)),
            child:
                const Icon(Icons.send_rounded, size: 17, color: Colors.white),
          ),
        ),
      ],
    );
  }
}
