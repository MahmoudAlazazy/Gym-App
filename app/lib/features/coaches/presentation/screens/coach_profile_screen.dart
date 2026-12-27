import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/constants/coach_defaults.dart';
import '../coach_profile_controller.dart';
import '../coach_profile_text.dart';
import '../widgets/coach_profile_parts.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/pull_to_refresh.dart';
import '../../../memberships/domain/entities/membership_plan.dart';
import '../specialty_labels.dart';
import '../../../memberships/domain/usecases/load_membership_offers.dart';
import '../../../memberships/presentation/widgets/membership_card.dart';
import '../../../memberships/domain/usecases/load_coach_plans.dart';
import '../../domain/entities/coach.dart';

/// What the coaches list hands the profile route: the coach, the name the card
/// showed, and his bundled artwork when the directory has no uploaded photo.
class CoachProfileArgs {
  const CoachProfileArgs({required this.coach, this.name, this.photoAsset});

  final Coach coach;
  final String? name;
  final String? photoAsset;
}

/// Reference: "Ahmed Khaled" coach profile. Full bleed hero, name, rating,
/// three stat tiles, About, and the memberships he sells.
///
/// The section lists his tiers by name only. The prices and what each tier
/// includes belong to the membership detail screen, which is one tap away, so
/// nothing here quotes a price or a count.
class CoachProfileScreen extends StatefulWidget {
  const CoachProfileScreen(
      {super.key,
      this.coach,
      this.name,
      this.photoUrl,
      this.photoAsset,
      this.loadPlans,
      this.loadOffers,
      this.onContinue,
      this.capture = false,
      this.captureKey,
      this.initialPlans,
      this.initialSelected,
      this.initialActive});

  /// The coach that was tapped. Null in a golden, which uses the reference
  /// content, and null if the route was opened without one.
  final Coach? coach;

  /// Kept for the golden, which names the reference coach.
  final String? name;

  /// His own photo. Only the reference coach falls back to bundled artwork.
  final String? photoUrl;

  /// Bundled artwork, used by the demo directory, which has no uploaded photos.
  final String? photoAsset;

  /// Reads this coach's own tiers. Null in a golden, which keeps the reference
  /// names; a real coach is priced by the API, never by a constant here.
  final LoadCoachPlans? loadPlans;

  /// Reads what he already asked this coach for. A request still pending says so
  /// on the page, and the button says it was sent instead of inviting a second
  /// one the API would refuse.
  final LoadMembershipOffers? loadOffers;

  /// Takes the client on to the receipt step for the tier he picked. Null in a
  /// golden, which has no coach to send him to.
  final void Function(Coach coach, MembershipPlan plan)? onContinue;

  /// Draws the page as a picture: no back or share button, no button pinned to
  /// the bottom, and no scrolling, so the whole page fits the frame it is given.
  /// The share button draws this copy off screen and hands the picture out.
  final bool capture;

  /// The boundary the capture is read from.
  final GlobalKey? captureKey;

  /// What the capture draws, handed in so it paints the same page at once
  /// instead of reading the API a second time.
  final List<MembershipPlan>? initialPlans;
  final int? initialSelected;
  final ActiveMembership? initialActive;

  String? get _photo {
    final own = coach?.avatarUrl ?? photoUrl;
    // A placeholder link is no photo at all: the default artwork draws instead.
    return CoachDefaults.isDefault(own) ? null : own;
  }

  String get _name => coach?.displayName ?? name ?? 'Ahmed Khaled';

  /// His own headline when he wrote one, otherwise the specialty in the
  /// page's language rather than the directory's English key.
  String? _headlineIn(AppLocalizations l) {
    final headline = coach?.headline?.trim();
    if (headline != null && headline.isNotEmpty) return headline;
    final specialty = specialtyLabel(l, coach?.specialty);
    return specialty.isEmpty ? null : specialty;
  }

  @override
  State<CoachProfileScreen> createState() => _CoachProfileScreenState();
}

class _CoachProfileScreenState extends State<CoachProfileScreen> {
  late final CoachProfileController _page = CoachProfileController(
    loadPlans: widget.loadPlans,
    loadOffers: widget.loadOffers,
    coachId: widget.coach?.id,
    capture: widget.capture,
    initialPlans: widget.initialPlans,
    initialSelected: widget.initialSelected,
    initialActive: widget.initialActive,
  );

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _page,
      builder: (context, _) => _pageView(context),
    );
  }

  Widget _pageView(BuildContext context) {
    final l = AppLocalizations.of(context);
    final coach = widget.coach;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        CoachProfileHero(
          photoAsset: widget.photoAsset,
          photoUrl: widget._photo,
          capture: widget.capture,
          onShare: _sharePage,
        ),
        CoachHeader(
          l: l,
          name: widget._name,
          headline: widget._headlineIn(l),
          rating: coach?.rating ?? 0,
          reviewsCount: coach?.reviewsCount ?? 0,
          clientsCount: coach?.clientsCount ?? 0,
          yearsExperience: coach?.yearsExperience,
          sessionsPerWeek: coach?.sessionsPerWeek,
          bio: coach?.bio,
          cards: _membershipCards(context),
        ),
      ],
    );

    // The picture the share button hands out: the page at its own height, with
    // nothing on it that only makes sense on a screen.
    if (widget.capture) {
      return RepaintBoundary(
        key: widget.captureKey,
        child: Material(color: AppColors.background, child: body),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          PullToRefresh(
            onRefresh: _page.refresh,
            child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(
                bottom: 132 + MediaQuery.of(context).padding.bottom),
            child: body,
          )),
          if (_chosenPlan != null && _page.active == null)
            Positioned(
              left: 17,
              right: 17,
              bottom: 7 + MediaQuery.of(context).padding.bottom,
              child: _bottomAction(context),
            ),
        ],
      ),
    );
  }

  /// Shares the page as one picture: the whole page, top to bottom, drawn off
  /// screen at its own height so no tier is cut off, written to a file and
  /// handed to the system sheet. A link would lose the page; a screenshot of
  /// the visible part would lose the rest of it.
  Future<void> _sharePage() async {
    final overlay = Overlay.of(context);
    final boundary = GlobalKey();
    final width = MediaQuery.of(context).size.width;
    final photo = widget._photo;
    // The photo has to be in memory before the off-screen copy paints, or the
    // picture ships with a placeholder where his face should be.
    if (photo != null && photo.isNotEmpty) {
      await precacheImage(NetworkImage(photo), context)
          .catchError((Object _) {});
    }
    if (!mounted) return;
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -10000,
        top: 0,
        child: SizedBox(
          width: width,
          child: Directionality(
            textDirection: Directionality.of(context),
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: EdgeInsets.zero,
                viewPadding: EdgeInsets.zero,
              ),
              child: CoachProfileScreen(
                coach: widget.coach,
                name: widget.name,
                photoUrl: widget.photoUrl,
                photoAsset: widget.photoAsset,
                capture: true,
                captureKey: boundary,
                initialPlans: _page.plans,
                initialSelected: _page.selected,
                initialActive: _page.active,
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      // One more turn, so the hero's photo is painted and not a blank box.
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final object = boundary.currentContext?.findRenderObject();
      if (object is! RenderRepaintBoundary) {
        throw StateError('nothing to draw');
      }
      // The page is tall, and a picture of it at three times its size is
      // tens of megabytes: on a phone that is the difference between a sheet
      // and a failed share. The ratio drops until the whole page fits about
      // 2600 pixels down, which is still sharper than the screen it is sent to.
      final ratio = (2600 / object.size.height).clamp(1.0, 3.0);
      final image = await object.toImage(pixelRatio: ratio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('no pixels');
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/fitclub-coach-profile.png');
      await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
      await Share.shareXFiles([XFile(file.path, mimeType: 'image/png')]);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).shareFailed)),
      );
    } finally {
      entry.remove();
    }
  }

  /// The reference names, for a build with no coach to price. Names only, the
  /// same as a real coach's section.
  List<Widget> _referenceRows(BuildContext context) {
    final l = AppLocalizations.of(context);
    MembershipPlan reference(
            String name, int price, int months, List<String> features) =>
        MembershipPlan(
          id: 'reference-$name',
          coachId: 'reference',
          name: name,
          priceMinor: price,
          intervalMonths: months,
          features: features,
        );
    final cards = [
      reference(
          l.planMonthly, 49900, 1, const ['4 sessions', 'Weekly follow-up']),
      reference(l.planThreeMonths, 129900, 3,
          const ['12 sessions', 'Weekly follow-up', 'Nutrition plan']),
    ];
    return [
      for (var i = 0; i < cards.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: MembershipCard(
            plan: cards[i],
            period: _period(cards[i]),
            selected: i == 0,
          ),
        ),
    ];
  }

  /// His tiers, one card each: the name, the price with the period it covers,
  /// and what that tier includes. Tapping a card picks it.
  List<Widget> _membershipCards(BuildContext context) {
    final l = AppLocalizations.of(context);
    final plans = _page.plans;
    if (plans.isEmpty) {
      if (!_page.plansLoaded) return _referenceRows(context);
      return [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Row(
            children: [
              Icon(
                  _page.plansFailed
                      ? Icons.cloud_off_rounded
                      : Icons.sell_outlined,
                  size: 20,
                  color: _page.plansFailed
                      ? AppColors.red
                      : AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: ScriptText(
                    _page.plansFailed ? _failureText(l) : l.plansEmpty,
                    style: AppTypography.bodyText
                        .copyWith(fontSize: 13, height: 1.35)),
              ),
              if (_page.plansFailed &&
                  widget.loadPlans != null &&
                  widget.coach != null)
                GestureDetector(
                  onTap: _reloadPlans,
                  child: ScriptText(l.retry,
                      style: AppTypography.label
                          .copyWith(fontSize: 12.5, color: AppColors.red)),
                ),
            ],
          ),
        ),
      ];
    }
    return [
      for (var i = 0; i < plans.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: MembershipCard(
            key: ValueKey('membership-${plans[i].id}'),
            plan: plans[i],
            period: _period(plans[i]),
            selected: i == _page.selected,
            onTap: () => _page.choose(i),
            // The link on the card goes where its words say: to that tier's own
            // page, with its receipt and its request.
            onDetails: () => _openDetails(plans[i]),
          ),
        ),
    ];
  }

  /// The period a price buys, in the client's own language.
  String _period(MembershipPlan plan) =>
      planPeriod(AppLocalizations.of(context), plan);

  /// The tier with the longest interval: the coach's own best value.

  MembershipPlan? get _chosenPlan {
    final plans = _page.plans;
    if (plans.isEmpty || _page.selected >= plans.length) return null;
    return plans[_page.selected];
  }

  void _continue() {
    final plan = _chosenPlan;
    if (plan == null) return;
    _openDetails(plan);
  }

  /// One tier's own page: its receipt and its request.
  void _openDetails(MembershipPlan plan) {
    final coach = widget.coach;
    final open = widget.onContinue;
    if (coach == null || open == null) return;
    open(coach, plan);
  }

  /// The page's one button. A client who already holds a tier is not sold a
  /// second one, so there is nothing under the page for him to press.
  Widget _bottomAction(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: _page.awaitingReview ? null : _continue,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.redDeep,
          foregroundColor: Colors.white,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Text(
            _page.awaitingReview
                ? l.membershipRequestSent
                : l.membershipContinue,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      ),
    );
  }

  /// An ended session and a read that failed are two different answers.
  String _failureText(AppLocalizations l) =>
      plansFailureText(l, _page.plansError);

  void _reloadPlans() => _page.retry();
}
