import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../notifications_controller.dart';

/// The bell in the home header, with the unread count on it.
///
/// The count comes from the same rows the list shows, so the badge can never
/// disagree with what he finds when he opens it. Nine or more reads as 9+ so the
/// badge never grows into the layout.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key, this.controller, this.onTap});

  final NotificationsController? controller;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final count = controller?.unreadCount ?? 0;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 34,
        height: 34,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Icons.notifications_none_rounded,
                size: 22, color: Colors.white),
            if (count > 0)
              Positioned(
                right: 0,
                top: 2,
                child: Container(
                  constraints:
                      const BoxConstraints(minWidth: 16, minHeight: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: AppColors.red,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.background, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    count > 9 ? '9+' : '$count',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 9.5,
                      height: 1.0,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
