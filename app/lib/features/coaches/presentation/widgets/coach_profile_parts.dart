import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/constants/coach_defaults.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_photo.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/formatters.dart';
import '../coach_profile_text.dart';
import 'coach_stat_tile.dart';

/// The top of the coach's page: his photo with the fade into the page, the back
/// arrow and the share button, then his name, the line under it, his figures
/// and his own words.
///
/// They were the body of the screen's build. Same pixels, moved out.

/// The hero: the portrait, the gradient that darkens the top strip and fades
/// into the page, and the two controls that sit on it.
class CoachProfileHero extends StatelessWidget {
  const CoachProfileHero({
    super.key,
    required this.photoAsset,
    required this.photoUrl,
    required this.capture,
    required this.onShare,
  });

  final String? photoAsset;

  /// Null when the coach has no photo of his own: the default artwork draws
  /// instead.
  final String? photoUrl;

  /// True for the off-screen copy that becomes the shared picture, where
  /// nothing that only makes sense on a screen is drawn.
  final bool capture;

  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final asset = photoAsset;
    return SizedBox(
      height: 232,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (asset != null)
            Image.asset(asset,
                fit: BoxFit.cover, alignment: Alignment.topCenter)
          else
            CoachPhoto(
              url: photoUrl,
              // The default artwork is a tall portrait with his face a third of
              // the way down: pinned to the top edge this wide hero would show
              // only the top of his head, so it is pulled up to where the face
              // is instead.
              alignment: CoachDefaults.isDefault(photoUrl)
                  ? const Alignment(0, -0.55)
                  : Alignment.topCenter,
              // The bundled artwork is under his photo, so the hero is never
              // empty; the initial stays as the last resort if even the artwork
              // cannot be decoded.
              fallback: const _HeroFallback(),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                // Only the top strip is darkened, for the back button, and the
                // foot fades into the page. The photo itself stays visible in
                // between.
                colors: [
                  Color(0xCC050505),
                  Color(0x00000000),
                  Color(0x00000000),
                  Color(0xE6050505),
                  AppColors.background,
                ],
                stops: [0, 0.14, 0.52, 0.84, 1],
              ),
            ),
          ),
          if (!capture)
            Positioned(
              left: 15,
              top: MediaQuery.of(context).padding.top + 8,
              child: BackChevron(onTap: () => Navigator.of(context).maybePop()),
            ),
          if (!capture)
            Positioned(
              right: 22,
              top: MediaQuery.of(context).padding.top + 2,
              child: GestureDetector(
                onTap: onShare,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.ios_share, size: 22, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeroFallback extends StatelessWidget {
  const _HeroFallback();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceRaised,
      child: Center(
        child: Icon(Icons.person_rounded,
            size: 56, color: AppColors.textSecondary.withOpacity(0.55)),
      ),
    );
  }
}

/// His name, the line under it, the rating when there are reviews behind it,
/// the figures he has, and his own words.
class CoachHeader extends StatelessWidget {
  const CoachHeader({
    super.key,
    required this.l,
    required this.name,
    required this.headline,
    required this.rating,
    required this.reviewsCount,
    required this.clientsCount,
    required this.yearsExperience,
    required this.sessionsPerWeek,
    required this.bio,
    required this.cards,
  });

  final AppLocalizations l;
  final String name;
  final String? headline;
  final double rating;
  final int reviewsCount;
  final int clientsCount;
  final int? yearsExperience;
  final double? sessionsPerWeek;
  final String? bio;

  /// The membership cards, drawn under the heading inside the same padding.
  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    final about = bio?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // One line, shrinking to fit: a long name must not push the rating
          // and the cards down the page.
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: ScriptText(name,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTypography.title.copyWith(
                      fontSize: 26, letterSpacing: -0.4, height: 1.35)),
            ),
          ),
          // Arabic ink runs past a 1.0 line box, so the name gets real air
          // under it rather than a hairline gap.
          const SizedBox(height: 16),
          Row(
            children: [
              Flexible(
                child: Text(headline ?? l.demoCoachHeadline,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.subtitle
                        .copyWith(fontSize: 13.5, color: Colors.white)),
              ),
              const SizedBox(width: 7),
              // A rating with no reviews behind it is not a number, it is
              // decoration. Print it only when somebody actually rated him.
              if (reviewsCount > 0) ...[
                const Icon(Icons.star_rounded, size: 18, color: AppColors.gold),
                const SizedBox(width: 4),
                ScriptText(rating.toStringAsFixed(1),
                    style: AppTypography.label
                        .copyWith(fontSize: 13.5, fontWeight: FontWeight.w600)),
                const SizedBox(width: 4),
                ScriptText('(${Formatters.compact(reviewsCount)})',
                    style: AppTypography.subtitle.copyWith(fontSize: 13.5)),
                // The count rides the same line as the rating, as the reference
                // has it, and again in the card below.
                if (clientsCount > 0) ...[
                  ScriptText(' · ',
                      style: AppTypography.subtitle.copyWith(fontSize: 13.5)),
                  ScriptText(
                      '${Formatters.count(clientsCount)} ${l.statClientsUnit}',
                      style: AppTypography.subtitle.copyWith(fontSize: 13.5)),
                ],
              ] else
                Flexible(
                  child: ScriptText(l.noReviewsYet,
                      style: AppTypography.subtitle.copyWith(fontSize: 13)),
                ),
            ],
          ),
          const SizedBox(height: 20),
          // One card per figure that exists for this coach: years on the
          // record, active clients, and the sessions he actually completed per
          // week. A figure with no field behind it gets no card, not a
          // plausible number.
          Row(
            children: [
              if (yearsExperience != null)
                Expanded(
                  child: CoachStatTile(
                      icon: Icons.calendar_today_outlined,
                      value: ScriptText.isolateRuns(
                          Formatters.count(yearsExperience!)),
                      caption: l.statYearsCaption),
                ),
              if (yearsExperience != null && clientsCount > 0)
                const SizedBox(width: 10),
              if (clientsCount > 0)
                Expanded(
                  child: CoachStatTile(
                      icon: Icons.people_alt_outlined,
                      value: ScriptText.isolateRuns(
                          Formatters.count(clientsCount)),
                      caption: l.statClientsUnit),
                ),
              if (sessionsPerWeek != null) ...[
                const SizedBox(width: 10),
                Expanded(
                  // One value, not a number with a stray slash over a caption:
                  // "4 / week" reads as one figure, the way the other two tiles
                  // read as one.
                  child: CoachStatTile(
                    icon: Icons.fitness_center_rounded,
                    value: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                            ScriptText.isolateRuns(
                                perWeekLabel(sessionsPerWeek!)),
                            style: AppTypography.stat),
                        Text(l.statWeekSuffix,
                            style:
                                AppTypography.subtitle.copyWith(fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Text(l.about,
              style: AppTypography.sectionTitle
                  .copyWith(fontSize: 20, height: 1.25)),
          const SizedBox(height: 7),
          // His own words when he wrote any. A coach who left it blank gets the
          // reference sentence, not an invented one, and never an empty gap
          // under the heading.
          //
          // A paragraph in one script keeps that script's own direction. A bio
          // he wrote in English, laid out as an Arabic paragraph, puts its full
          // stop at the front of the line; read as Latin it ends where he ended
          // it.
          ScriptText(
            about.isNotEmpty ? about : l.demoCoachBio,
            style:
                AppTypography.bodyText.copyWith(fontSize: 13.5, height: 1.38),
          ),
          const SizedBox(height: 18),
          Text(l.membershipDetailTitle,
              style: AppTypography.sectionTitle
                  .copyWith(fontSize: 20, height: 1.25)),
          const SizedBox(height: 10),
          ...cards,
        ],
      ),
    );
  }
}
