import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The chat, as one round red button in the strip above the bar.
///
/// It sits in a strip of its own rather than over the page, so nothing is ever
/// underneath it, at any scroll position, in either language.
class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, this.onTap, this.unread = 0, this.label = ''});

  final VoidCallback? onTap;

  /// Messages he has not read. Drawn as a count, never a bare dot: the number
  /// is the reason to tap.
  final int unread;

  /// What a screen reader says this button is.
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.red,
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x66000000),
                      blurRadius: 14,
                      offset: Offset(0, 6)),
                ],
              ),
              child: const Icon(Icons.chat_bubble_rounded,
                  color: Colors.white, size: 25),
            ),
            if (unread > 0)
              PositionedDirectional(
                top: -4,
                end: -4,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text('$unread',
                      style: const TextStyle(
                          color: AppColors.red,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
