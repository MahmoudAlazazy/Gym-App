import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/formatters.dart';
import '../../../memberships/domain/entities/membership_plan.dart';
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

/// Reference: "أحمد خالد" coach profile. Full bleed hero, name, rating,
/// three stat tiles, About, two plan cards, red Subscribe button.
class CoachProfileScreen extends StatefulWidget {
  const CoachProfileScreen(
      {super.key,
      this.coach,
      this.name,
      this.photoUrl,
      this.photoAsset,
      this.plans = const [],
      this.loadPlans,
      this.onSubscribe});

  /// The coach that was tapped. Null in a golden, which uses the reference
  /// content, and null if the route was opened without one.
  final Coach? coach;

  /// Kept for the golden, which names the reference coach.
  final String? name;

  /// His own photo. Only the reference coach falls back to bundled artwork.
  final String? photoUrl;

  /// Bundled artwork, used by the demo directory, which has no uploaded photos.
  final String? photoAsset;

  /// What this coach sells, in his own order and at his own prices. Empty in a
  /// golden, which keeps the reference cards, and empty for a coach with no
  /// active plan.
  final List<MembershipPlan> plans;

  /// Reads this coach's own tiers. Null in a golden, which keeps the reference
  /// cards; a real coach is priced by the API, never by a constant here.
  final LoadCoachPlans? loadPlans;

  /// Subscribes the client to this coach on the plan he picked. Null in a
  /// golden, and null when the coach has no plan to buy: then the button is
  /// off, not live and empty.
  final void Function(MembershipPlan plan)? onSubscribe;

  String? get _photo => coach?.coverUrl ?? photoUrl;

  String get _name => coach?.displayName ?? name ?? 'أحمد خالد';

  String? get _headline => coach?.headline ?? coach?.specialty;

  @override
  State<CoachProfileScreen> createState() => _CoachProfileScreenState();
}

class _CoachProfileScreenState extends State<CoachProfileScreen> {
  int _plan = 0;

  late List<MembershipPlan> _plans = widget.plans;

  /// True once the coach's own tiers came back. Before that, a screen with no
  /// API to ask keeps the reference cards a golden expects.
  bool _plansLoaded = false;

  @override
  void initState() {
    super.initState();
    final load = widget.loadPlans;
    final coach = widget.coach;
    if (load == null || coach == null) return;
    // The coach's own memberships, read once. A failure leaves the section
    // empty and the button off rather than showing a price he never set.
    load(coach.id).then((plans) {
      if (!mounted) return;
      setState(() {
        _plans = plans;
        _plansLoaded = true;
        if (_plan >= plans.length) _plan = 0;
      });
    }).catchError((Object _) {
      if (!mounted) return;
      setState(() {
        _plans = const [];
        _plansLoaded = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
                bottom: 92 + MediaQuery.of(context).padding.bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 264,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (widget.photoAsset != null)
                        Image.asset(widget.photoAsset!,
                            fit: BoxFit.cover, alignment: Alignment.topCenter)
                      else if (widget._photo == null)
                        // No photo at all: his initial, at the size the hero
                        // is, so the top of the page is never an empty block.
                        ColoredBox(
                          color: AppColors.surfaceRaised,
                          child: Center(
                              child: UserAvatar(name: widget._name, size: 168)),
                        )
                      else
                        Image.network(
                          widget._photo!,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          // A photo that will not load shows his initial rather
                          // than an empty frame.
                          errorBuilder: (_, __, ___) => ColoredBox(
                            color: AppColors.surfaceRaised,
                            child: Center(
                                child: UserAvatar(name: widget._name, size: 168)),
                          ),
                        ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            // Only the top strip is darkened, for the back
                            // button, and the foot fades into the page. The
                            // photo itself stays visible in between.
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
                      Positioned(
                        left: 15,
                        top: MediaQuery.of(context).padding.top + 8,
                        child: BackChevron(onTap: () => Navigator.of(context).maybePop()),
                      ),
                      Positioned(
                        right: 28,
                        top: MediaQuery.of(context).padding.top + 8,
                        child: const Icon(Icons.ios_share, size: 22, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 17),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ScriptText(widget._name, style: AppTypography.title.copyWith(fontSize: 30, letterSpacing: -0.6, height: 1.0)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Flexible(
                            child: Text(widget._headline ??
                                    AppLocalizations.of(context).demoCoachHeadline,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.subtitle
                                    .copyWith(fontSize: 13.5, color: Colors.white)),
                          ),
                          const SizedBox(width: 7),
                          // A rating with no reviews behind it is not a number,
                          // it is decoration. Print it only when somebody
                          // actually rated him.
                          if ((widget.coach?.reviewsCount ?? 0) > 0) ...[
                            const Icon(Icons.star_rounded,
                                size: 18, color: AppColors.gold),
                            const SizedBox(width: 4),
                            ScriptText(
                                (widget.coach?.rating ?? 0).toStringAsFixed(1),
                                style: AppTypography.label.copyWith(
                                    fontSize: 13.5, fontWeight: FontWeight.w600)),
                            const SizedBox(width: 4),
                            ScriptText(
                                '(${Formatters.compact(widget.coach!.reviewsCount)})',
                                style: AppTypography.subtitle.copyWith(fontSize: 13.5)),
                          ] else
                            Flexible(
                              child: ScriptText(
                                  AppLocalizations.of(context).noReviewsYet,
                                  style: AppTypography.subtitle.copyWith(fontSize: 13)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 23),
                      // Two tiles, each half the row. The coach record has no
                      // honest count of programs or exercises, so there is no
                      // third tile rather than one with an invented number.
                      Row(
                        children: [
                          Expanded(
                            child: _statTile(
                                icon: Icons.calendar_today_outlined,
                                value: ScriptText.isolateRuns(
                                    AppLocalizations.of(context).profileYearsValue(
                                        widget.coach?.yearsExperience ?? 5))),
                          ),
                          const SizedBox(width: 10),
                          // No count on the record means no tile: a made-up
                          // 4,200 next to a real name is a lie with a font.
                          if ((widget.coach?.clientsCount ?? 0) > 0)
                            Expanded(
                              child: _statTile(
                                  icon: Icons.people_alt_outlined,
                                  value: ScriptText.isolateRuns(
                                      '${Formatters.count(widget.coach!.clientsCount)} '
                                      '${AppLocalizations.of(context).statClientsUnit}')),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(AppLocalizations.of(context).about,
                          style: AppTypography.sectionTitle
                              .copyWith(fontSize: 20, height: 1.25)),
                      const SizedBox(height: 7),
                      Text(
                        AppLocalizations.of(context).demoCoachBio,
                        style: AppTypography.bodyText.copyWith(fontSize: 13.5, height: 1.38),
                      ),
                      const SizedBox(height: 18),
                      Text(AppLocalizations.of(context).plans,
                          style: AppTypography.sectionTitle
                              .copyWith(fontSize: 20, height: 1.25)),
                      // The badge rides above the right card, so the heading
                      // keeps clear of it.
                      const SizedBox(height: 16),
                      ..._planRows(context),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 17,
            right: 17,
            // Clear of the home indicator on a gesture-nav phone.
            bottom: 7 + MediaQuery.of(context).padding.bottom,
            child: PrimaryButton(
              // The price on the button is the picked plan's own price, never a
              // price the coach did not set.
              label: AppLocalizations.of(context)
                  // A picked plan carries its own price. With nothing to buy the
                  // button is off and keeps the reference wording.
                  .demoSubscribePrice(_selectedPlan?.priceText ?? 'EGP 499'),
              height: 43,
              onPressed: _canSubscribe ? () => widget.onSubscribe!(_selectedPlan!) : null,
            ),
          ),
        ],
      ),
    );
  }

  /// The reference cards, for a build with no coach to price.
  List<Widget> _referenceCards(BuildContext context) => [
        Row(
          children: [
            Expanded(
                child: _planCard(
                    index: 0,
                    title: AppLocalizations.of(context).planMonthly,
                    price: 'EGP 499')),
            const SizedBox(width: 11),
            Expanded(
              child: _planCard(
                index: 1,
                title: AppLocalizations.of(context).planThreeMonths,
                price: 'EGP 1,299',
                badge: AppLocalizations.of(context).bestValue,
              ),
            ),
          ],
        ),
      ];

  /// His plans, two to a row, each with its own name and price.
  List<Widget> _planRows(BuildContext context) {
    final plans = _plans;
    if (plans.isEmpty) {
      // Nothing was asked for (a golden) keeps the reference cards; a coach the
      // API says sells nothing gets no cards and no live button.
      return _plansLoaded ? const <Widget>[] : _referenceCards(context);
    }
    final rows = <Widget>[];
    for (var i = 0; i < plans.length; i += 2) {
      final pair = plans.skip(i).take(2).toList();
      rows.add(Row(
        children: [
          for (var j = 0; j < pair.length; j++) ...[
            if (j > 0) const SizedBox(width: 11),
            Expanded(
              child: _planCard(
                index: i + j,
                title: pair[j].name,
                price: pair[j].priceText,
              ),
            ),
          ],
          if (pair.length == 1) const Spacer(),
        ],
      ));
      if (i + 2 < plans.length) rows.add(const SizedBox(height: 11));
    }
    return rows;
  }

  MembershipPlan? get _selectedPlan {
    final plans = _plans;
    if (plans.isEmpty || _plan >= plans.length) return null;
    return plans[_plan];
  }

  bool get _canSubscribe => widget.onSubscribe != null && _selectedPlan != null;

  Widget _statTile({required IconData icon, required Object value}) {
    return Container(
      height: 81,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 21, color: Colors.white),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: value is Widget
                  ? DefaultTextStyle.merge(
                      style: AppTypography.stat, child: value)
                  : Text('$value', style: AppTypography.stat),
            ),
          ),
        ],
      ),
    );
  }

  Widget _planCard({
    required int index,
    required String title,
    required String price,
    String? badge,
  }) {
    final bool selected = _plan == index;
    return GestureDetector(
      onTap: () => setState(() => _plan = index),
      child: Container(
        height: 94,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF150E0F) : const Color(0xFF131313),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.red : AppColors.hairlineStrong,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (badge != null)
              Positioned(
                top: -11,
                left: 0,
                right: 0,
                child: Center(
                    child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.red,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    badge,
                    style: AppTypography.label.copyWith(fontSize: 10.5, fontWeight: FontWeight.w600),
                  ),
                )),
              ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ScriptText(title, style: AppTypography.label.copyWith(fontSize: 13.5)),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(price, style: AppTypography.title.copyWith(fontSize: 22)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
