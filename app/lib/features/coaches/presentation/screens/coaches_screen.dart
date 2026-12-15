import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/navigation/app_routes.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/app_chip.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/coach.dart';
import '../coaches_controller.dart';
import 'coach_profile_screen.dart';

/// One row of the coaches list. The presentation layer owns this shape; the
/// data layer maps a Coach entity into it.
class CoachCardData {
  const CoachCardData({
    required this.name,
    required this.role,
    required this.rating,
    required this.reviews,
    required this.priceMinor,
    required this.photoAsset,
    this.photoUrl,
    this.coach,
    this.subscribed = false,
  });

  final String name;
  final String role;
  final double rating;
  final String reviews;
  final int priceMinor; // EGP, in minor units (piastres)
  final String photoAsset;

  /// The coach's own photo, when the directory carries one.
  final String? photoUrl;

  /// The coach himself, so a tap can open his page. Null in the demo list.
  final Coach? coach;
  final bool subscribed;
}

/// Reference: "COACHES". Italic condensed title, search, filter chips,
/// then cards with the photo bleeding to the card edge.
class CoachesScreen extends StatefulWidget {
  const CoachesScreen({super.key, this.coaches, this.controller});

  /// The list to show. Null means the demo directory, which is built from the
  /// copy so the Arabic build reads Arabic.
  final List<CoachCardData>? coaches;

  /// When the app is running against a backend this is the real directory; the
  /// goldens and the design review pass nothing and keep the demo list.
  final CoachesController? controller;

  /// The demo directory the design review and the goldens use. Every card has
  /// a real coach behind it, so a tap opens that coach and not a stranger.
  static List<CoachCardData> demoCoaches(AppLocalizations l) {
    CoachCardData card(
      String id,
      String name,
      String role,
      double rating,
      int reviewsCount,
      String asset, {
      bool subscribed = false,
    }) =>
        CoachCardData(
          name: name,
          role: role,
          rating: rating,
          reviews: Formatters.compact(reviewsCount, arabic: l.localeName.startsWith('ar')),
          priceMinor: 49900,
          photoAsset: asset,
          subscribed: subscribed,
          coach: Coach(
            id: id,
            headline: role,
            displayName: name,
            rating: rating,
            reviewsCount: reviewsCount,
          ),
        );
    return [
      card('demo-coach-1', l.demoCoach1Name, l.roleStrength, 4.9, 4200,
          'assets/images/coach1.jpg'),
      card('demo-coach-2', l.demoCoach2Name, l.roleFatLoss, 4.8, 3100,
          'assets/images/coach2.jpg',
          subscribed: true),
      card('demo-coach-3', l.demoCoach3Name, l.roleCalisthenics, 4.7,
          1800, 'assets/images/coach3.jpg'),
    ];
  }

  @override
  State<CoachesScreen> createState() => _CoachesScreenState();
}

class _CoachesScreenState extends State<CoachesScreen> {
  int _filter = 0;

  @override
  void initState() {
    super.initState();
    // With a backend this is the real directory; the design goldens pass no
    // controller and keep the demo list.
    widget.controller?.load();
  }

  /// What the list shows: the loaded directory when there is one, otherwise the
  /// list handed in. A coach with no name yet shows a placeholder rather than an
  /// invented one, and a coach with no artwork shows the empty frame.
  List<CoachCardData> _cards(AppLocalizations l) {
    final controller = widget.controller;
    if (controller == null || controller.coaches.isEmpty) {
      return widget.coaches ?? CoachesScreen.demoCoaches(l);
    }
    return controller.coaches.map((c) => _card(c, l)).toList();
  }

  CoachCardData _card(Coach coach, AppLocalizations l) => CoachCardData(
        name: coach.displayName ?? l.coachFallbackName,
        role: coach.specialty ?? coach.headline ?? '',
        rating: coach.rating,
        reviews: '(${Formatters.compact(coach.reviewsCount, arabic: l.localeName.startsWith('ar'))})',
        priceMinor: coach.priceMinor ?? 0,
        photoAsset: '',
        // The directory is the only readable place for a browsing client: a
        // coach's profile row is not visible until he is subscribed to him.
        photoUrl: coach.coverUrl,
        coach: coach,
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final filters = [
      l.filterAll,
      l.filterStrength,
      l.filterFatLoss,
      l.filterCalisthenics,
    ];
    final cards = _cards(l);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 52),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l.coachesTitle, style: AppTypography.screenTitle),
                  const Icon(Icons.search, size: 23, color: Colors.white),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 32,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 7),
                itemBuilder: (context, index) => AppChip(
                  label: filters[index],
                  selected: _filter == index,
                  onTap: () => setState(() => _filter = index),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                itemCount: cards.length,
                separatorBuilder: (_, __) => const SizedBox(height: 18),
                itemBuilder: (context, index) {
                  final card = cards[index];
                  final coach = card.coach;
                  return _CoachCard(
                    coach: card,
                    // Every card opens the coach it names.
                    onTap: coach == null
                        ? null
                        : () => Navigator.of(context).pushNamed(
                              AppRoutes.coachProfile,
                              arguments: CoachProfileArgs(
                                coach: coach,
                                name: card.name,
                                photoAsset: card.photoAsset.isEmpty
                                    ? null
                                    : card.photoAsset,
                              ),
                            ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoachCard extends StatelessWidget {
  const _CoachCard({required this.coach, this.onTap});

  final CoachCardData coach;
  final VoidCallback? onTap;

  /// The bundled artwork in the demo list, the coach's own photo from the
  /// directory when it has one, and his initial otherwise. A real coach never
  /// renders as an empty rectangle.
  Widget _photo(CoachCardData coach) {
    if (coach.photoAsset.isNotEmpty) {
      return Image.asset(coach.photoAsset, fit: BoxFit.cover);
    }
    final url = coach.photoUrl;
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _initials(coach.name),
      );
    }
    return _initials(coach.name);
  }

  Widget _initials(String? name) => ColoredBox(
        color: AppColors.surfaceAlt,
        child: Center(child: UserAvatar(name: name, size: 78)),
      );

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
                      ScriptText(coach.name, style: AppTypography.title.copyWith(fontSize: 19, letterSpacing: -0.3)),
                      const SizedBox(height: 4),
                      ScriptText(coach.role, style: AppTypography.subtitle.copyWith(fontSize: 13.5)),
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
                          const Icon(Icons.star_rounded, size: 16, color: AppColors.gold),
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
                      Row(
                        children: [
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                AppLocalizations.of(context)
                                    .pricePerMonth(Formatters.egp(coach.priceMinor)),
                                style: AppTypography.label.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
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
                              style: AppTypography.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700),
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
            Positioned(
              top: 9,
              right: 11,
              child: Container(
                height: 22,
                padding: const EdgeInsets.symmetric(horizontal: 9),
                decoration: BoxDecoration(
                  color: AppColors.green,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.verified_rounded, size: 12, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(
                      AppLocalizations.of(context).subscribedBadge,
                      style: AppTypography.label.copyWith(fontSize: 11, fontWeight: FontWeight.w600),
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
