import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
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
      this.onOpenMemberships});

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

  /// Opens the membership detail for one of his tiers, or for the section when
  /// no tier was named. Null in a golden, which has no coach to open.
  final void Function(Coach coach, String? planId)? onOpenMemberships;

  String? get _photo => coach?.coverUrl ?? photoUrl;

  String get _name => coach?.displayName ?? name ?? 'Ahmed Khaled';

  String? get _headline => coach?.headline ?? coach?.specialty;

  @override
  State<CoachProfileScreen> createState() => _CoachProfileScreenState();
}

class _CoachProfileScreenState extends State<CoachProfileScreen> {
  List<MembershipPlan> _plans = const [];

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
                bottom: 24 + MediaQuery.of(context).padding.bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 232,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (widget.photoAsset != null)
                        Image.asset(widget.photoAsset!,
                            fit: BoxFit.cover, alignment: Alignment.topCenter)
                      else if (widget._photo == null)
                        _heroFallback()
                      else
                        Image.network(
                          widget._photo!,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          // Until the photo is decoded, and if it never loads,
                          // the hero shows his initial: a deliberate fallback,
                          // never a black rectangle.
                          frameBuilder: (context, child, frame, wasSync) {
                            if (wasSync || frame != null) return child;
                            return _heroFallback();
                          },
                          errorBuilder: (_, __, ___) => _heroFallback(),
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
                            // The count rides the same line as the rating, as
                            // the reference has it, and again in the card below.
                            if (widget.coach!.clientsCount > 0) ...[
                              ScriptText(' · ',
                                  style: AppTypography.subtitle.copyWith(fontSize: 13.5)),
                              ScriptText(
                                  '${Formatters.count(widget.coach!.clientsCount)} '
                                  '${AppLocalizations.of(context).statClientsUnit}',
                                  style: AppTypography.subtitle.copyWith(fontSize: 13.5)),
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
                                  caption: AppLocalizations.of(context).statYearsCaption),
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
                                  caption: AppLocalizations.of(context).statClientsUnit),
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
                                        style: AppTypography.subtitle.copyWith(fontSize: 12)),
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
                      Text(
                        AppLocalizations.of(context).demoCoachBio,
                        style: AppTypography.bodyText.copyWith(fontSize: 13.5, height: 1.38),
                      ),
                      const SizedBox(height: 18),
                      Text(AppLocalizations.of(context).membershipDetailTitle,
                          style: AppTypography.sectionTitle
                              .copyWith(fontSize: 20, height: 1.25)),
                      const SizedBox(height: 10),
                      ..._membershipRows(context),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The reference names, for a build with no coach to price. Names only, the
  /// same as a real coach's section.
  List<Widget> _referenceRows(BuildContext context) {
    final l = AppLocalizations.of(context);
    return [
      _membershipRow(l.planMonthly),
      const SizedBox(height: 10),
      _membershipRow(l.planThreeMonths),
    ];
  }

  /// His tiers, by name, one row each. A real coach gets a sentence when he has
  /// nothing for sale or the read failed: "no memberships" and "the read failed"
  /// are different answers and both have to be readable.
  List<Widget> _membershipRows(BuildContext context) {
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
                  size: 20, color: _plansFailed ? AppColors.red : AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: ScriptText(_plansFailed ? _failureText(l) : l.plansEmpty,
                    style: AppTypography.bodyText.copyWith(fontSize: 13, height: 1.35)),
              ),
              if (_plansFailed && widget.loadPlans != null && widget.coach != null)
                GestureDetector(
                  onTap: _reloadPlans,
                  child: ScriptText(l.retry,
                      style: AppTypography.label.copyWith(fontSize: 12.5, color: AppColors.red)),
                ),
            ],
          ),
        ),
      ];
    }
    final coach = widget.coach;
    final open = widget.onOpenMemberships;
    return [
      for (var i = 0; i < plans.length; i++) ...[
        if (i > 0) const SizedBox(height: 10),
        _membershipRow(
          plans[i].name,
          key: ValueKey('membership-${plans[i].id}'),
          onTap: coach != null && open != null ? () => open(coach, plans[i].id) : null,
        ),
      ],
    ];
  }

  /// One tier name with a chevron. No price, no count, no description.
  Widget _membershipRow(String name, {Key? key, VoidCallback? onTap}) {
    return GestureDetector(
      key: key,
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            Expanded(
              child: ScriptText(name,
                  maxLines: 2,
                  style: AppTypography.title.copyWith(fontSize: 14.5)),
            ),
            const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textDim),
          ],
        ),
      ),
    );
  }

  /// An ended session and a read that failed are two different answers.
  String _failureText(AppLocalizations l) {
    final error = _plansError;
    return error is AppException && error.isSessionExpired ? l.plansSessionExpired : l.plansFailed;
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
  String _perWeek(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1);

  Widget _statTile({required IconData icon, required Object value, String? caption}) {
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
