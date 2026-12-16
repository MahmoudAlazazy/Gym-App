import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/constants/coach_defaults.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_photo.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/formatters.dart';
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
  List<MembershipPlan> _plans = const [];

  /// The tier he is on. The longest interval is the coach's own best value, so
  /// that is the one a page opens on, and the card says it is selected.
  int _selected = 0;

  /// True when this coach already has a request from him waiting for review.
  bool _awaitingReview = false;

  /// The membership he already holds with this coach, when he holds one. Its
  /// tier is the selected card, and the page's one button ends it instead of
  /// selling him a second one.
  ActiveMembership? _active;

  /// True once the coach's own tiers came back. Before that, a screen with no
  /// API to ask keeps the reference cards a golden expects.
  bool _plansLoaded = false;

  /// True when the read itself failed, so the section can offer a retry instead
  /// of claiming the coach sells nothing.
  bool _plansFailed = false;

  /// What the read threw, so an ended session is not reported as a connection
  /// problem: the two need different words from the client.
  Object? _plansError;

  @override
  void initState() {
    super.initState();
    if (widget.capture) {
      _plans = widget.initialPlans ?? const [];
      _plansLoaded = _plans.isNotEmpty;
      _selected = widget.initialSelected ?? _bestValue(_plans);
      _active = widget.initialActive;
      _awaitingReview = false;
      return;
    }
    final load = widget.loadPlans;
    final coach = widget.coach;
    final offers = widget.loadOffers;
    if (offers != null && coach != null) {
      offers().then((value) {
        if (!mounted) return;
        final active = value.active;
        setState(() {
          _awaitingReview = value.pending?.coachId == coach.id;
          _active =
              active != null && active.coachId == coach.id ? active : null;
        });
        _selectHeldTier();
      }).catchError((Object _) {
        // A read that fails says nothing about his request: leave the page as it
        // opened rather than claiming there is nothing waiting.
      });
    }
    if (load == null || coach == null) return;
    // The coach's own memberships, read once. A failure leaves the section
    // empty and the button off rather than showing a price he never set.
    load(coach.id).then((plans) {
      if (!mounted) return;
      setState(() {
        _plans = plans;
        _plansLoaded = true;
        _selected = _bestValue(plans);
      });
      _selectHeldTier();
    }).catchError((Object error) {
      if (!mounted) return;
      setState(() {
        _plans = const [];
        _plansLoaded = true;
        _plansFailed = true;
        _plansError = error;
      });
    });
  }

  /// The tier he is on is the one the page marks, whether or not it is the
  /// longest: a membership he holds is not a suggestion.
  void _selectHeldTier() {
    final active = _active;
    if (active == null || _plans.isEmpty) return;
    final index =
        _plans.indexWhere((p) => p.intervalMonths == active.intervalMonths);
    if (index >= 0 && index != _selected) setState(() => _selected = index);
  }

  @override
  Widget build(BuildContext context) {
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 232,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (widget.photoAsset != null)
                Image.asset(widget.photoAsset!,
                    fit: BoxFit.cover, alignment: Alignment.topCenter)
              else
                CoachPhoto(
                  url: widget._photo,
                  // The default artwork is a tall portrait with his face
                  // a third of the way down: pinned to the top edge this
                  // wide hero would show only the top of his head, so it
                  // is pulled up to where the face is instead.
                  alignment: CoachDefaults.isDefault(widget._photo)
                      ? const Alignment(0, -0.55)
                      : Alignment.topCenter,
                  // The bundled artwork is under his photo, so the hero
                  // is never empty; the initial stays as the last resort
                  // if even the artwork cannot be decoded.
                  fallback: _heroFallback(),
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
              if (!widget.capture)
                Positioned(
                  left: 15,
                  top: MediaQuery.of(context).padding.top + 8,
                  child: BackChevron(
                      onTap: () => Navigator.of(context).maybePop()),
                ),
              if (!widget.capture)
                Positioned(
                  right: 22,
                  top: MediaQuery.of(context).padding.top + 2,
                  child: GestureDetector(
                    onTap: _sharePage,
                    behavior: HitTestBehavior.opaque,
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child:
                          Icon(Icons.ios_share, size: 22, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // One line, shrinking to fit: a long name must not push
              // the rating and the cards down the page.
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: ScriptText(widget._name,
                      maxLines: 1,
                      softWrap: false,
                      style: AppTypography.title.copyWith(
                          fontSize: 26, letterSpacing: -0.4, height: 1.35)),
                ),
              ),
              // Arabic ink runs past a 1.0 line box, so the name gets
              // real air under it rather than a hairline gap.
              const SizedBox(height: 16),
              Row(
                children: [
                  Flexible(
                    child: Text(
                        widget._headlineIn(AppLocalizations.of(context)) ??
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
                    ScriptText((widget.coach?.rating ?? 0).toStringAsFixed(1),
                        style: AppTypography.label.copyWith(
                            fontSize: 13.5, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 4),
                    ScriptText(
                        '(${Formatters.compact(widget.coach!.reviewsCount)})',
                        style: AppTypography.subtitle.copyWith(fontSize: 13.5)),
                    // The count rides the same line as the rating, as
                    // the reference has it, and again in the card below.
                    if (widget.coach!.clientsCount > 0) ...[
                      ScriptText(' · ',
                          style:
                              AppTypography.subtitle.copyWith(fontSize: 13.5)),
                      ScriptText(
                          '${Formatters.count(widget.coach!.clientsCount)} '
                          '${AppLocalizations.of(context).statClientsUnit}',
                          style:
                              AppTypography.subtitle.copyWith(fontSize: 13.5)),
                    ],
                  ] else
                    Flexible(
                      child: ScriptText(
                          AppLocalizations.of(context).noReviewsYet,
                          style: AppTypography.subtitle.copyWith(fontSize: 13)),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              // One card per figure that exists for this coach: years
              // on the record, active clients, and the sessions he
              // actually completed per week. A figure with no field
              // behind it gets no card, not a plausible number.
              Row(
                children: [
                  if (widget.coach?.yearsExperience != null)
                    Expanded(
                      child: _statTile(
                          icon: Icons.calendar_today_outlined,
                          value: ScriptText.isolateRuns(
                              Formatters.count(widget.coach!.yearsExperience!)),
                          caption:
                              AppLocalizations.of(context).statYearsCaption),
                    ),
                  if (widget.coach?.yearsExperience != null &&
                      widget.coach!.clientsCount > 0)
                    const SizedBox(width: 10),
                  if ((widget.coach?.clientsCount ?? 0) > 0)
                    Expanded(
                      child: _statTile(
                          icon: Icons.people_alt_outlined,
                          value: ScriptText.isolateRuns(
                              Formatters.count(widget.coach!.clientsCount)),
                          caption:
                              AppLocalizations.of(context).statClientsUnit),
                    ),
                  if (widget.coach?.sessionsPerWeek != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      // One value, not a number with a stray slash over
                      // a caption: "4 / week" reads as one figure, the
                      // way the other two tiles read as one.
                      child: _statTile(
                        icon: Icons.fitness_center_rounded,
                        value: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                                ScriptText.isolateRuns(
                                    _perWeek(widget.coach!.sessionsPerWeek!)),
                                style: AppTypography.stat),
                            Text(AppLocalizations.of(context).statWeekSuffix,
                                style: AppTypography.subtitle
                                    .copyWith(fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Text(AppLocalizations.of(context).about,
                  style: AppTypography.sectionTitle
                      .copyWith(fontSize: 20, height: 1.25)),
              const SizedBox(height: 7),
              // His own words when he wrote any. A coach who left it
              // blank gets the reference sentence, not an invented one,
              // and never an empty gap under the heading.
              //
              // A paragraph in one script keeps that script's own
              // direction. A bio he wrote in English, laid out as an
              // Arabic paragraph, puts its full stop at the front of the
              // line; read as Latin it ends where he ended it.
              ScriptText(
                (widget.coach?.bio?.trim().isNotEmpty ?? false)
                    ? widget.coach!.bio!.trim()
                    : AppLocalizations.of(context).demoCoachBio,
                style: AppTypography.bodyText
                    .copyWith(fontSize: 13.5, height: 1.38),
              ),
              const SizedBox(height: 18),
              Text(AppLocalizations.of(context).membershipDetailTitle,
                  style: AppTypography.sectionTitle
                      .copyWith(fontSize: 20, height: 1.25)),
              const SizedBox(height: 10),
              ..._membershipCards(context),
            ],
          ),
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
          SingleChildScrollView(
            padding: EdgeInsets.only(
                bottom: 132 + MediaQuery.of(context).padding.bottom),
            child: body,
          ),
          if (_chosenPlan != null && _active == null)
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
                initialPlans: _plans,
                initialSelected: _selected,
                initialActive: _active,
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
    final plans = _plans;
    if (plans.isEmpty) {
      if (!_plansLoaded) return _referenceRows(context);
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
              Icon(_plansFailed ? Icons.cloud_off_rounded : Icons.sell_outlined,
                  size: 20,
                  color:
                      _plansFailed ? AppColors.red : AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: ScriptText(_plansFailed ? _failureText(l) : l.plansEmpty,
                    style: AppTypography.bodyText
                        .copyWith(fontSize: 13, height: 1.35)),
              ),
              if (_plansFailed &&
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
            selected: i == _selected,
            onTap: () => setState(() => _selected = i),
            // The link on the card goes where its words say: to that tier's own
            // page, with its receipt and its request.
            onDetails: () => _openDetails(plans[i]),
          ),
        ),
    ];
  }

  /// The period a price buys, in the client's own language.
  String _period(MembershipPlan plan) {
    final l = AppLocalizations.of(context);
    return plan.isMonthly
        ? l.periodMonthly
        : l.periodMonths(plan.intervalMonths);
  }

  /// The tier with the longest interval: the coach's own best value.
  int _bestValue(List<MembershipPlan> plans) {
    var best = 0;
    for (var i = 1; i < plans.length; i++) {
      if (plans[i].intervalMonths > plans[best].intervalMonths) best = i;
    }
    return best;
  }

  MembershipPlan? get _chosenPlan {
    final plans = _plans;
    if (plans.isEmpty || _selected >= plans.length) return null;
    return plans[_selected];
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
        onPressed: _awaitingReview ? null : _continue,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.redDeep,
          foregroundColor: Colors.white,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Text(
            _awaitingReview ? l.membershipRequestSent : l.membershipContinue,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      ),
    );
  }

  /// An ended session and a read that failed are two different answers.
  String _failureText(AppLocalizations l) {
    final error = _plansError;
    return error is AppException && error.isSessionExpired
        ? l.plansSessionExpired
        : l.plansFailed;
  }

  void _reloadPlans() {
    final load = widget.loadPlans;
    final coach = widget.coach;
    if (load == null || coach == null) return;
    setState(() {
      _plansFailed = false;
      _plansLoaded = false;
      _plansError = null;
    });
    load(coach.id).then((plans) {
      if (!mounted) return;
      setState(() {
        _plans = plans;
        _plansLoaded = true;
        _selected = _bestValue(plans);
      });
    }).catchError((Object error) {
      if (!mounted) return;
      setState(() {
        _plans = const [];
        _plansLoaded = true;
        _plansFailed = true;
        _plansError = error;
      });
    });
  }

  /// No photo, or not yet: a quiet mark on the page's own surface, not a giant
  /// letter pretending to be a photograph.
  Widget _heroFallback() => ColoredBox(
        color: AppColors.surfaceRaised,
        child: Center(
          child: Icon(Icons.person_rounded,
              size: 56, color: AppColors.textSecondary.withOpacity(0.55)),
        ),
      );

  /// 4.0 -> "4", 2.5 -> "2.5": a whole week reads as a whole number.
  String _perWeek(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);

  Widget _statTile(
      {required IconData icon, required Object value, String? caption}) {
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
          if (caption != null) ...[
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ScriptText(caption,
                    style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
