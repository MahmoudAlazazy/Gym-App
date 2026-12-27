import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The chat, as one round red button.
///
/// It rides in the bottom bar itself: a button that floats over the page covers
/// the last card, and a strip of its own above the bar is a band of empty screen
/// on every tab. In the bar it is one more thing to tap and takes nothing from
/// the page.
class ChatBubble extends StatelessWidget {
  const ChatBubble({
    super.key,
    this.onTap,
    this.unread = 0,
    this.label = '',
    this.size = 56,
  });

  /// The circle's diameter. The bar's cell is 44; a capture can ask for the
  /// larger one.
  final double size;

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
              width: size,
              height: size,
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
              child: Icon(Icons.chat_bubble_rounded,
                  color: Colors.white, size: size * 0.45),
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
