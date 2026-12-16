import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/constants/coach_defaults.dart';
import '../../../../core/ui/navigation/app_routes.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/app_chip.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/coach.dart';
import '../coaches_controller.dart';
import '../specialty_labels.dart';
import 'coach_profile_screen.dart';

/// One row of the coaches list. The presentation layer owns this shape; the
/// data layer maps a Coach entity into it.
class CoachCardData {
  const CoachCardData({
    required this.name,
    required this.role,
    this.roleRaw = '',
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

  /// The specialty exactly as the directory stores it, so a search for
  /// "strength" still finds a card that reads «قوة».
  final String roleRaw;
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
          reviews: Formatters.compact(reviewsCount,
              arabic: l.localeName.startsWith('ar')),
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
      card('demo-coach-3', l.demoCoach3Name, l.roleCalisthenics, 4.7, 1800,
          'assets/images/coach3.jpg'),
    ];
  }

  @override
  State<CoachesScreen> createState() => _CoachesScreenState();
}

class _CoachesScreenState extends State<CoachesScreen> {
  /// Which specialty chip is on. All is index 0.
  int _filter = 0;

  /// The search box is behind the magnifier: closed until he taps it, so the
  /// list keeps the reference's clean header.
  bool _searching = false;
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    // With a backend this is the real directory; the design goldens pass no
    // controller and keep the demo list. The read finishes after this frame, so
    // the screen listens: without that, the list it drew while the request was
    // in flight stayed on screen for good, and the demo coaches with it.
    final controller = widget.controller;
    if (controller == null) return;
    controller.addListener(_onDirectoryChanged);
    controller.load();
  }

  void _onDirectoryChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onDirectoryChanged);
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  /// Search is a real query over the directory: name, headline and specialty.
  /// It waits for a pause in typing so a name is one request, not eight.
  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      final controller = widget.controller;
      if (controller == null) {
        setState(() {});
      } else {
        controller.search(value).then((_) {
          if (mounted) setState(() {});
        });
      }
    });
    setState(() {});
  }

  /// The chips come from the specialties the directory actually has, so no chip
  /// stands for a category with no coach behind it. They are kept from the
  /// unfiltered load so a search does not shrink the chip row.
  List<String> _knownSpecialties = const [];

  List<String> _specialties(List<CoachCardData> loaded) {
    if (_search.text.trim().isEmpty)
      _knownSpecialties = _scanSpecialties(loaded);
    return _knownSpecialties;
  }

  List<String> _scanSpecialties(List<CoachCardData> loaded) {
    final seen = <String>[];
    for (final card in loaded) {
      final value = card.role.trim();
      if (value.isEmpty) continue;
      // A chip is a category, not a paragraph: a coach whose specialty is a
      // sentence is found under All, and his sentence stays on his card.
      final words =
          value.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      if (words > 3 || value.length > 26) continue;
      // The label is already in the page's language; capitalising it is only
      // for the Latin keys that came through unchanged.
      final label = value[0].toUpperCase() + value.substring(1);
      final key = label.toLowerCase();
      if (seen.any((s) => s.toLowerCase() == key)) continue;
      seen.add(label);
    }
    return seen;
  }

  bool _matchesQuery(CoachCardData card, String query) {
    if (query.trim().isEmpty) return true;
    final needle = query.trim().toLowerCase();
    return card.name.toLowerCase().contains(needle) ||
        card.role.toLowerCase().contains(needle) ||
        card.roleRaw.toLowerCase().contains(needle);
  }

  /// What the list shows: the loaded directory when there is one, otherwise the
  /// list handed in. A coach with no name yet shows a placeholder rather than an
  /// invented one, and a coach with no artwork shows the empty frame.
  List<CoachCardData> _allCards(AppLocalizations l) {
    final controller = widget.controller;
    // The demo cards carry ids this API has never heard of, so they are only
    // ever a design-review list: a live build that showed them would send a fake
    // coach id to the server the moment one was tapped.
    if (controller == null) {
      return widget.coaches ?? CoachesScreen.demoCoaches(l);
    }
    return controller.coaches.map((c) => _card(c, l)).toList();
  }

  List<CoachCardData> _cards(AppLocalizations l) {
    final all = _allCards(l);
    final specialties = _specialties(all);
    final chosen = _filter > 0 && _filter <= specialties.length
        ? specialties[_filter - 1]
        : null;
    // With no controller the demo list is filtered here; with one, the server
    // already applied the query and the chip narrows what came back.
    final query = widget.controller == null ? _search.text : '';
    return all
        .where((card) =>
            chosen == null || card.role.toLowerCase() == chosen.toLowerCase())
        .where((card) => _matchesQuery(card, query))
        .toList();
  }

  CoachCardData _card(Coach coach, AppLocalizations l) => CoachCardData(
        name: coach.displayName ?? l.coachFallbackName,
        role: specialtyLabel(l, coach.specialty ?? coach.headline) == ''
            ? (coach.headline ?? '')
            : specialtyLabel(l, coach.specialty ?? coach.headline),
        roleRaw: coach.specialty ?? coach.headline ?? '',
        rating: coach.rating,
        reviews:
            '(${Formatters.compact(coach.reviewsCount, arabic: l.localeName.startsWith('ar'))})',
        priceMinor: coach.priceMinor ?? 0,
        photoAsset: '',
        // The directory is the only readable place for a browsing client: a
        // coach's profile row is not visible until he is subscribed to him.
        // It is his own photo, never a cover: the card falls back to the
        // bundled coach artwork when he has none.
        photoUrl:
            CoachDefaults.isDefault(coach.avatarUrl) ? null : coach.avatarUrl,
        subscribed: coach.isSubscribed,
        coach: coach,
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cards = _cards(l);
    final filters = [l.filterAll, ..._specialties(_allCards(l))];
    if (_filter > filters.length - 1) _filter = 0;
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
                  GestureDetector(
                    key: const ValueKey('coaches-search-toggle'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _searching = !_searching),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(_searching ? Icons.close : Icons.search,
                          size: 23, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            if (_searching) ...[
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _search,
                  autofocus: true,
                  onChanged: _onSearchChanged,
                  style: AppTypography.bodyText.copyWith(fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: l.coachesSearchHint,
                    hintStyle: AppTypography.subtitle.copyWith(fontSize: 13),
                    filled: true,
                    fillColor: AppColors.field,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ],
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
              child: cards.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: widget.controller?.busy == true
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: AppColors.red))
                            // A failed read is not an empty directory: the two
                            // look nothing alike to the person reading them.
                            : widget.controller?.failure != null
                                ? Builder(builder: (context) {
                                    final text = loadFailureText(
                                        l, widget.controller!.failure);
                                    return LoadErrorState(
                                      title: text.title,
                                      message: text.message,
                                      retryLabel: l.retry,
                                      onRetry: widget.controller!.load,
                                    );
                                  })
                                : Text(l.coachesEmpty,
                                    textAlign: TextAlign.center,
                                    style: AppTypography.subtitle
                                        .copyWith(fontSize: 13.5)),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 84),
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
                          Row(
                            children: [
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    AppLocalizations.of(context).pricePerMonth(
                                        Formatters.egp(coach.priceMinor,
                                            arabic: AppLocalizations.of(context)
                                                .localeName
                                                .startsWith('ar'))),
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
