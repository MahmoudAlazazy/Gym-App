import 'package:flutter/material.dart';

import '../../../../core/constants/coach_defaults.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/coach.dart';

class CoachCard extends StatelessWidget {
  const CoachCard({required this.coach, this.onTap});

  final CoachCardData coach;
  final VoidCallback? onTap;

  /// The coach's own photo from the directory when it has one, and the default
  /// coach artwork when it does not: a real coach never renders as an empty
  /// rectangle.
  ///
  /// The network picture is painted as a background rather than laid out as an
  /// image widget, so the card keeps the height its text needs instead of
  /// growing to the photo's own proportions. A picture that fails to load leaves
  /// the plain frame behind it, never initials.
  Widget _photo(CoachCardData coach) {
    if (coach.photoAsset.isNotEmpty) {
      return Image.asset(coach.photoAsset, fit: BoxFit.cover);
    }
    // The artwork is a tall portrait; this keeps his face in the frame rather
    // than the top of his head.
    const alignment = Alignment(0, -0.35);
    final own = coach.photoUrl?.trim() ?? '';
    return Stack(
      fit: StackFit.expand,
      children: [
        // The bundled artwork is painted first, so a coach with no photo of his
        // own never waits on the network, and one whose photo cannot be fetched
        // shows the artwork instead of an empty frame.
        const DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            image: DecorationImage(
              image: CoachDefaults.defaultPhoto,
              fit: BoxFit.cover,
              alignment: alignment,
            ),
          ),
        ),
        if (own.isNotEmpty)
          DecoratedBox(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: NetworkImage(own),
                fit: BoxFit.cover,
                alignment: alignment,
                onError: (_, __) {},
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        // The card grows with what is on it: a three-line specialty pushes the
        // rating, the price and the button down instead of landing on top of
        // them. 168 is the floor the one-line cards keep.
        constraints: const BoxConstraints(minHeight: 168),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // IntrinsicHeight lets the photo column match the height the text
            // needs, which is what stretch needs when the height is not fixed.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: 131, child: _photo(coach)),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(17, 24, 10, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ScriptText(coach.name,
                              style: AppTypography.title
                                  .copyWith(fontSize: 19, letterSpacing: -0.3)),
                          const SizedBox(height: 4),
                          ScriptText(coach.role,
                              style: AppTypography.subtitle
                                  .copyWith(fontSize: 13.5)),
                          const SizedBox(height: 8),
                          // The score first, then the star, then the count in
                          // brackets. Left to right on purpose: in the right-to-left
                          // paragraph the bracketed count jumped ahead of the score.
                          Row(
                            textDirection: TextDirection.ltr,
                            children: [
                              Text(
                                '${coach.rating}',
                                textDirection: TextDirection.ltr,
                                style: AppTypography.label.copyWith(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.star_rounded,
                                  size: 16, color: AppColors.gold),
                              const SizedBox(width: 4),
                              Text(
                                coach.reviews,
                                textDirection: TextDirection.ltr,
                                style: AppTypography.label.copyWith(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          // The price lives on the coach's own page, with the
                          // plans it belongs to: a directory is for choosing a
                          // coach, and a number under every name turns it into
                          // a price list.
                          Row(
                            children: [
                              // The slot the price used to fill is kept, so the
                              // button stays where it was: the card is arranged
                              // once, and taking something out does not move the
                              // thing beside it.
                              const Spacer(),
                              Container(
                                width: 63,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: AppColors.red,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  AppLocalizations.of(context).view,
                                  style: AppTypography.label.copyWith(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (coach.subscribed)
              // Anchored to the card's top-right corner, as the reference has it:
              // the top edge sits on the card's top edge, the right edge is flush
              // with the card's right edge and the card's own corner clips it, and
              // only the left end is rounded.
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  height: 26,
                  padding: const EdgeInsets.only(left: 11, right: 12),
                  decoration: const BoxDecoration(
                    color: AppColors.green,
                    borderRadius:
                        BorderRadius.horizontal(left: Radius.circular(13)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.verified_user_rounded,
                          size: 14, color: Colors.white),
                      const SizedBox(width: 5),
                      Text(
                        AppLocalizations.of(context).subscribedBadge,
                        style: AppTypography.label.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class CoachCardData {
  const CoachCardData({
    required this.name,
    required this.role,
    this.roleRaw = '',
    required this.rating,
    required this.reviews,
    required this.photoAsset,
    this.photoUrl,
    this.coach,
    this.subscribed = false,
  });

  final String name;
  final String role;

  /// The specialty exactly as the directory stores it, so a search for
  /// "strength" still finds a card that reads «قوة».
  final String roleRaw;
  final double rating;
  final String reviews;
  final String photoAsset;

  /// The coach's own photo, when the directory carries one.
  final String? photoUrl;

  /// The coach himself, so a tap can open his page. Null in the demo list.
  final Coach? coach;
  final bool subscribed;
}
