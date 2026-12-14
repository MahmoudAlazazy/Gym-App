import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/app_chip.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/coach.dart';
import '../coaches_controller.dart';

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
  final bool subscribed;
}

/// Reference: "COACHES". Italic condensed title, search, filter chips,
/// then cards with the photo bleeding to the card edge.
class CoachesScreen extends StatefulWidget {
  const CoachesScreen({super.key, this.coaches = demoCoaches, this.controller});

  final List<CoachCardData> coaches;

  /// When the app is running against a backend this is the real directory; the
  /// goldens and the design review pass nothing and keep the demo list.
  final CoachesController? controller;

  static const List<CoachCardData> demoCoaches = [
    CoachCardData(
      name: 'Ahmed Khaled',
      role: 'Strength Coach',
      rating: 4.9,
      reviews: '(4.2k)',
      priceMinor: 49900,
      photoAsset: 'assets/images/coach1.jpg',
    ),
    CoachCardData(
      name: 'Omar Hassan',
      role: 'Fat Loss Specialist',
      rating: 4.8,
      reviews: '(3.1k)',
      priceMinor: 49900,
      photoAsset: 'assets/images/coach2.jpg',
      subscribed: true,
    ),
    CoachCardData(
      name: 'Karim Adel',
      role: 'Calisthenics Coach',
      rating: 4.7,
      reviews: '(1.8k)',
      priceMinor: 49900,
      photoAsset: 'assets/images/coach3.jpg',
    ),
  ];

  @override
  State<CoachesScreen> createState() => _CoachesScreenState();
}

class _CoachesScreenState extends State<CoachesScreen> {
  int _filter = 0;
  static const List<String> _filters = ['All', 'Strength', 'Fat Loss', 'Calisthenics'];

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
  List<CoachCardData> get _cards {
    final controller = widget.controller;
    if (controller == null || controller.coaches.isEmpty) return widget.coaches;
    return controller.coaches.map(_card).toList();
  }

  CoachCardData _card(Coach coach) => CoachCardData(
        name: coach.displayName ?? 'Coach',
        role: coach.specialty ?? coach.headline ?? '',
        rating: coach.rating,
        reviews: '(${coach.reviewsCount})',
        priceMinor: coach.priceMinor ?? 0,
        photoAsset: '',
        // The directory is the only readable place for a browsing client: a
        // coach's profile row is not visible until he is subscribed to him.
        photoUrl: coach.coverUrl,
      );

  @override
  Widget build(BuildContext context) {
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
                  Text(AppLocalizations.of(context).coachesTitle, style: AppTypography.screenTitle),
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
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 7),
                itemBuilder: (context, index) => AppChip(
                  label: _filters[index],
                  selected: _filter == index,
                  onTap: () => setState(() => _filter = index),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                itemCount: _cards.length,
                separatorBuilder: (_, __) => const SizedBox(height: 18),
                itemBuilder: (context, index) => _CoachCard(coach: _cards[index]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoachCard extends StatelessWidget {
  const _CoachCard({required this.coach});

  final CoachCardData coach;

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
    return Container(
      height: 168,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 131, child: _photo(coach)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(17, 24, 10, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ScriptText(coach.name, style: AppTypography.title.copyWith(fontSize: 19, letterSpacing: -0.3)),
                      const SizedBox(height: 4),
                      Text(coach.role, style: AppTypography.subtitle.copyWith(fontSize: 13.5)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, size: 16, color: AppColors.gold),
                          const SizedBox(width: 4),
                          Text(
                            '${coach.rating} ${coach.reviews}',
                            style: AppTypography.label.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${Formatters.egp(coach.priceMinor)} / month',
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
                              'View',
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
                      'Subscribed',
                      style: AppTypography.label.copyWith(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
