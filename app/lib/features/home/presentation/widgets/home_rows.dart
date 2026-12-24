import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import 'home_donut_painter.dart';
import 'home_stat_card.dart';

/// The home page's rows, each one its own widget.
///
/// They were private methods on the screen. Same pixels: the header with the
/// person's own photo, the banner for a read that failed, today's session row,
/// and the weekly progress pair.

/// His own photo or his initial, the greeting, and the bell.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.welcome,
    required this.firstName,
    required this.avatarUrl,
    required this.bell,
  });

  final String welcome;
  final String firstName;
  final String? avatarUrl;
  final Widget bell;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // His own photo, or his initial. A bundled stranger's face on every
        // account was the most visible wrong thing on the screen.
        UserAvatar(name: firstName, photoUrl: avatarUrl, size: 42),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(welcome,
                style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
            const SizedBox(height: 1),
            Text(
              firstName,
              style: AppTypography.title
                  .copyWith(fontSize: 16, letterSpacing: -0.2),
            ),
          ],
        ),
        const Spacer(),
        bell,
      ],
    );
  }
}

/// What went wrong, and the one thing that can fix it.
class HomeFailureBanner extends StatelessWidget {
  const HomeFailureBanner({
    super.key,
    required this.title,
    required this.body,
    required this.retryLabel,
    required this.onRetry,
  });

  final String title;
  final String body;
  final String retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.red.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 18, color: AppColors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppTypography.caption.copyWith(
                        fontSize: 12.5, color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(body,
                    style: AppTypography.caption
                        .copyWith(fontSize: 11.5, color: AppColors.textDim)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onRetry,
            child: Text(retryLabel,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.gold)),
          ),
        ],
      ),
    );
  }
}

/// Today's session: the thumbnail, its name and meta, and the start button.
class HomeWorkoutRow extends StatelessWidget {
  const HomeWorkoutRow({
    super.key,
    required this.title,
    required this.summary,
    required this.startLabel,
    required this.onStart,
  });

  final String title;
  final String summary;
  final String startLabel;

  /// Null with no destination: the button is off, not a live control that does
  /// nothing.
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 73,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset('assets/images/thumb_push.jpg',
                width: 56, height: 57, fit: BoxFit.cover),
          ),
          // A few pixels less on the photo and the gap: the session name fits
          // on one line at this width, and two lines stay there for longer ones.
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Two lines, and the meta line stays under the title rather
                // than beside it: a session name is not squeezed to fit a button.
                ScriptText(
                  title,
                  style: AppTypography.title
                      .copyWith(fontSize: 13.5, letterSpacing: 0, height: 1.2),
                  maxLines: 2,
                ),
                const SizedBox(height: 3),
                Text(summary,
                    style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 58,
            height: 25,
            child: ElevatedButton(
              onPressed: onStart,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.red,
                elevation: 0,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(startLabel,
                  style: AppTypography.label
                      .copyWith(fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }
}

/// The week's donut and the streak.
class HomeProgressRow extends StatelessWidget {
  const HomeProgressRow({
    super.key,
    required this.fraction,
    required this.percentLabel,
    required this.streakLabel,
    required this.streakValue,
  });

  final double fraction;
  final String percentLabel;
  final String streakLabel;
  final String streakValue;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 135,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Center(
                child: SizedBox(
                  width: 104,
                  height: 104,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(104, 104),
                        painter: HomeDonutPainter(progress: fraction),
                      ),
                      Text(
                        percentLabel,
                        style: AppTypography.title
                            .copyWith(fontSize: 22, letterSpacing: -0.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            // The streak is the only figure here with data behind it. The API
            // records no burned calories, so that card is left out rather than
            // showing a number nobody logged.
            child: HomeStatCard(
              icon: Icons.calendar_today_rounded,
              label: streakLabel,
              value: streakValue,
            ),
          ),
        ],
      ),
    );
  }
}
