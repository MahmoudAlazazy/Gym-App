import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/membership_plan.dart';
import '../memberships_controller.dart';
import 'membership_confirmation_screen.dart';

/// Reference: "MEMBERSHIPS" - his tier structure, EGP prices, reached from
/// Profile. Checkout is not connected yet, so choosing a tier says so plainly
/// instead of pretending a payment happened.
class MembershipsScreen extends StatefulWidget {
  const MembershipsScreen(
      {super.key,
      this.controller,
      this.onMessageCoach,
      this.onManage,
      this.photoAsset,
      this.onMenu});

  /// The menu button over the photo. Null in a golden, where nothing is tapped.
  final VoidCallback? onMenu;

  /// A coach photo bundled with the app, for a build with no backend (a golden).
  final String? photoAsset;

  final MembershipsController? controller;

  /// The honest primary action: the conversation with the coach who owns the
  /// plan. Null in a golden.
  final VoidCallback? onMessageCoach;

  /// Opens the coach behind this membership. Null in a golden.
  final VoidCallback? onManage;

  @override
  State<MembershipsScreen> createState() => _MembershipsScreenState();
}

class _MembershipsScreenState extends State<MembershipsScreen> {
  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    if (controller != null && !controller.isDemo) {
      controller.load();
    }
  }

  MembershipOffers get _view => widget.controller?.offers ?? _demoOffers(context);

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null) return _body();
    return AnimatedBuilder(animation: controller, builder: (context, _) => _body());
  }

  Widget _body() {
    final active = _view.active;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(active),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // The reference's small muted label over the big heading.
                    Text(AppLocalizations.of(context).availableLabel,
                        style: AppTypography.label.copyWith(
                            fontSize: 10.5,
                            // No tracking on Arabic: it breaks the joining.
                            letterSpacing:
                                Localizations.localeOf(context).languageCode == 'ar' ? 0 : 2.4,
                            color: AppColors.textMuted)),
                    const SizedBox(height: 5),
                    Text(AppLocalizations.of(context).membershipsTitle,
                        style: AppTypography.screenTitle.copyWith(fontSize: 26, height: 1)),
                    if (_view.coachName != null) ...[
                      const SizedBox(height: 5),
                      Text(AppLocalizations.of(context).withCoach(_view.coachName!),
                          style: AppTypography.subtitle.copyWith(fontSize: 12.5)),
                    ],
                    const SizedBox(height: 12),
                    if (active != null) ...[
                      Text(AppLocalizations.of(context).plans,
                          style: AppTypography.sectionTitle.copyWith(fontSize: 15)),
                      const SizedBox(height: 10),
                      _tierRow(active),
                      const SizedBox(height: 10),
                      _paymentRow(active),
                      const SizedBox(height: 10),
                      const Divider(height: 1, thickness: 0.6, color: AppColors.hairline),
                      const SizedBox(height: 10),
                      _factTiles(active),
                      const SizedBox(height: 10),
                      const Divider(height: 1, thickness: 0.6, color: AppColors.hairline),
                      const SizedBox(height: 10),
                      _primaryAction(),
                      const SizedBox(height: 10),
                      _manageRow(),
                      const SizedBox(height: 18),
                    ],
                    if (_view.pending != null) ...[
                      _pendingCard(_view.pending!),
                      const SizedBox(height: 18),
                    ],
                    // A member already has his tiers and his next payment above;
                    // the chooser is for someone who has not subscribed yet.
                    if (active == null) ...[
                      if (_view.plans.isEmpty)
                        _emptyState()
                      else ...[
                        Text(AppLocalizations.of(context).chooseTier,
                            style: AppTypography.sectionTitle.copyWith(fontSize: 15)),
                        const SizedBox(height: 12),
                        for (final plan in _view.plans) ...[
                          _planCard(plan, current: false),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The coach's photo across the very top of the screen, edge to edge, with the
  /// app mark and the back chevron on one side and the menu on the other, and the
  /// notice hanging over its foot - the reference's shape.
  Widget _header(ActiveMembership? active) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            SizedBox(
              height: 172,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _headerPhoto(),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x99050505), Color(0x33050505), Color(0xD9050505)],
                        stops: [0, 0.42, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 6,
                    left: 2,
                    child: Row(
                      children: [
                        BackChevron(onTap: () => Navigator.of(context).maybePop()),
                        const SizedBox(width: 6),
                        Text('FIT CLUB',
                            style: AppTypography.label.copyWith(
                                fontSize: 12.5,
                                letterSpacing: 3,
                                fontWeight: FontWeight.w800,
                                color: Colors.white)),
                      ],
                    ),
                  ),
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 4,
                    right: 12,
                    child: GestureDetector(
                      onTap: widget.onMenu,
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.menu_rounded, size: 24, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(left: 12, right: 12, bottom: -34, child: _infoBanner(context)),
          ],
        ),
        const SizedBox(height: 30),
      ],
    );
  }

  Widget _headerPhoto() {
    final asset = widget.photoAsset;
    if (asset != null) {
      return Image.asset(asset, fit: BoxFit.cover, alignment: Alignment.topCenter);
    }
    final url = _view.coachAvatarUrl;
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        // Until the photo is decoded, and if it never loads, the header keeps a
        // quiet placeholder rather than a black rectangle.
        frameBuilder: (context, child, frame, wasSync) =>
            (wasSync || frame != null) ? child : _headerPlaceholder(),
        errorBuilder: (_, __, ___) => _headerPlaceholder(),
      );
    }
    return _headerPlaceholder();
  }

  Widget _headerPlaceholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1C1C1C), Color(0xFF0A0A0A)],
        ),
      ),
      child: const Center(
        child: Icon(Icons.person_rounded, size: 62, color: AppColors.textMuted),
      ),
    );
  }

  Widget _infoBanner(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0x2EE6171F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x55E6171F)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, size: 20, color: AppColors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.membershipsBannerTitle,
                    style: AppTypography.label.copyWith(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(l.membershipsBannerBody,
                    style: AppTypography.caption.copyWith(fontSize: 11.5, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tierRow(ActiveMembership active) {
    final plans = _view.plans;
    if (plans.isEmpty) return _emptyState();
    final shown = plans.take(3).toList();
    return Row(
      children: [
        for (var i = 0; i < shown.length; i++) ...[
          if (i > 0) const SizedBox(width: 9),
          Expanded(child: _tierCard(shown[i], current: active.planName == shown[i].name)),
        ],
      ],
    );
  }

  Widget _tierCard(MembershipPlan plan, {required bool current}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: current ? AppColors.red : AppColors.hairlineStrong,
          width: current ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScriptText(plan.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(fontSize: 12.5)),
          const SizedBox(height: 6),
          SizedBox(
            height: 24,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(Formatters.egp(plan.priceMinor),
                  maxLines: 1, style: AppTypography.title.copyWith(fontSize: 19)),
            ),
          ),
          const SizedBox(height: 2),
          // The plan's own period, small and quiet under its price: "/month" for
          // the monthly tier, "/3 months" for the quarterly one, and never a
          // monthly figure invented for a plan that is not monthly.
          Text(
            // The plan's own period under its price: the reference's "/MONTH"
            // shape in English, and in Arabic the period word, because a slash
            // before an Arabic word fights the line's direction. Isolated so
            // "3 شهور" keeps its order.
            _periodCaption(plan),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(fontSize: 10.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  String _periodCaption(MembershipPlan plan) {
    final l = AppLocalizations.of(context);
    final period =
        plan.isMonthly ? l.perMonthShort : l.perMonthsShort(plan.intervalMonths);
    if (Localizations.localeOf(context).languageCode == 'ar') {
      return ScriptText.isolateRuns(period);
    }
    // Some period labels already carry their own slash ("/mo"); prefixing
    // another would print "/ / MO".
    final word = period.trim();
    final clean = word.startsWith('/') ? word.substring(1).trim() : word;
    return '/${clean.toUpperCase()}';
  }

  Widget _paymentRow(ActiveMembership active) {
    final l = AppLocalizations.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final stateColour = active.isPending
        ? AppColors.gold
        : active.isExpired
            ? AppColors.red
            : AppColors.green;
    Widget cell(String label, String value, {Color? valueColour}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: AppTypography.caption.copyWith(fontSize: 11, color: AppColors.textMuted)),
            const SizedBox(height: 4),
            Text(value,
                style: AppTypography.label
                    .copyWith(fontSize: 14, color: valueColour ?? Colors.white)),
          ],
        );
    return Row(
      children: [
        Expanded(
          child: cell(
            l.nextPaymentLabel,
            active.renewsOn == null
                ? '\u2014'
                : Formatters.dateShort(active.renewsOn!, arabic: arabic),
          ),
        ),
        Expanded(child: cell(l.statusLabel, _statusText(active), valueColour: stateColour)),
      ],
    );
  }

  Widget _factTiles(ActiveMembership active) {
    final l = AppLocalizations.of(context);
    Widget tile(IconData icon, String title, String line) => Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 17, color: AppColors.textSecondary),
                const SizedBox(height: 6),
                ScriptText(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(fontSize: 12)),
                const SizedBox(height: 2),
                ScriptText(line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(fontSize: 11)),
              ],
            ),
          ),
        );
    return Row(
      children: [
        tile(Icons.event_repeat_rounded, l.periodLabel,
            active.intervalMonths == 1 ? l.perMonthLong : l.perMonths(active.intervalMonths)),
        const SizedBox(width: 9),
        tile(Icons.payments_outlined, l.priceLabel, Formatters.egp(active.priceMinor)),
        const SizedBox(width: 9),
        tile(Icons.verified_outlined, l.statusLabel, _statusText(active)),
      ],
    );
  }

  /// The state word in the reader's language. The raw API value is English and
  /// belongs in the payload, not on a screen an Arabic reader is using.
  String _statusText(ActiveMembership active) {
    final l = AppLocalizations.of(context);
    if (active.isPending) return l.statusPendingLabel;
    if (active.isExpired) return l.statusExpiredLabel;
    if (active.isActive) return l.statusActiveLabel;
    return active.status;
  }

  /// What "manage" can honestly do today: show the plan he is on and hand him to
  /// the coach, because the API has no operation that changes a tier.
  Future<void> _manageSheet() async {
    final active = _view.active;
    if (active == null) return;
    final l = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(active.planName, style: AppTypography.title.copyWith(fontSize: 18)),
              const SizedBox(height: 6),
              _priceLine(
                priceMinor: active.priceMinor,
                period: active.intervalMonths == 1
                    ? l.perMonthShort
                    : l.perMonthsShort(active.intervalMonths),
              ),
              const SizedBox(height: 12),
              Text(l.manageSheetBody,
                  style: AppTypography.subtitle.copyWith(fontSize: 12.5, height: 1.4)),
              const SizedBox(height: 16),
              PrimaryButton(
                label: l.talkToCoach,
                height: 44,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  widget.onMessageCoach?.call();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _primaryAction() {
    return PrimaryButton(
      label: AppLocalizations.of(context).talkToCoach,
      height: 46,
      onPressed: widget.onMessageCoach,
      // The reference's arrow. It is a directional icon, so it points the way
      // the reader reads: right in English, left in Arabic.
      icon: const Icon(Icons.arrow_forward_rounded, size: 18, color: Colors.white),
    );
  }

  Widget _manageRow() {
    return GestureDetector(
      onTap: widget.onManage ?? _manageSheet,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            const Icon(Icons.tune_rounded, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(AppLocalizations.of(context).manageMembership,
                  style: AppTypography.label.copyWith(fontSize: 13)),
            ),
            const Icon(Icons.chevron_left_rounded, size: 18, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  /// Price and period on one line, each its own isolated run: the price keeps
  /// Latin digit order and the period stays a separate word, so nothing can
  /// drag a slash or the period into the middle of the amount.
  Widget _priceLine({required int priceMinor, required String period, bool light = false}) {
    final priceStyle = light
        ? AppTypography.subtitle.copyWith(fontSize: 13.5, color: const Color(0xFFE8D6D6))
        : AppTypography.label.copyWith(fontSize: 14, color: AppColors.red);
    return Row(
      children: [
        ScriptText(Formatters.egp(priceMinor), style: priceStyle),
        const SizedBox(width: 6),
        Text(period,
            style: light
                ? AppTypography.caption.copyWith(fontSize: 12, color: const Color(0xFFE8D6D6))
                : AppTypography.caption.copyWith(fontSize: 12.5, color: AppColors.textMuted)),
      ],
    );
  }

  Widget _planCard(MembershipPlan plan, {required bool current}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: current ? AppColors.red : AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScriptText(plan.name,
              style: AppTypography.title.copyWith(fontSize: 17, letterSpacing: -0.2)),
          const SizedBox(height: 6),
          _priceLine(
            priceMinor: plan.priceMinor,
            period: plan.isMonthly
                ? AppLocalizations.of(context).perMonthShort
                : AppLocalizations.of(context).perMonthsShort(plan.intervalMonths),
          ),
          if (plan.description != null) ...[
            const SizedBox(height: 4),
            Text(plan.description!,
                style: AppTypography.subtitle.copyWith(fontSize: 12.5, height: 1.45)),
          ],
          if (plan.features.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final feature in plan.features)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(Icons.check_rounded, size: 14, color: AppColors.green),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(feature,
                          style: AppTypography.subtitle.copyWith(fontSize: 12.5)),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            width: double.infinity,
            child: ElevatedButton(
              onPressed: current ? null : () => _choose(plan),
              style: ElevatedButton.styleFrom(
                backgroundColor: current ? AppColors.surfaceRaised : AppColors.red,
                disabledBackgroundColor: AppColors.surfaceRaised,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                current
                    ? AppLocalizations.of(context).yourCurrentTier
                    : AppLocalizations.of(context).choosePlan(plan.name),
                style: AppTypography.label.copyWith(
                    fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Text(
        _view.hasCoach
            ? AppLocalizations.of(context).noTiersCoach(_view.coachName!)
            : AppLocalizations.of(context).noTiersYet,
        style: AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5),
      ),
    );
  }

  Future<void> _choose(MembershipPlan plan) async {
    final controller = widget.controller;
    final demo = controller == null || controller.isDemo;
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (_) => MembershipConfirmationScreen(
        plan: plan,
        coachName: _view.coachName,
        demo: demo,
        onUploadReceipt: demo ? null : controller.uploadReceipt,
        onSubmit: demo ? null : (path) => controller.submitReceipt(plan, path),
        onSaved: demo ? null : ServiceLocator.notificationPresenter.ensurePermission,
      ),
    ));
    // Coming back from a real submission: re-read so the pending state shows.
    if (!demo) await controller.load();
  }

  Widget _pendingCard(ActiveMembership pending) {
    final l = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x66FFC53D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.pendingMembership,
              style: AppTypography.label.copyWith(
                  fontSize: 10.5, letterSpacing: 1.2, color: AppColors.gold)),
          const SizedBox(height: 8),
          ScriptText(pending.planName,
              style: AppTypography.title.copyWith(fontSize: 19, letterSpacing: -0.3)),
          const SizedBox(height: 3),
          Text(
            '${Formatters.egp(pending.priceMinor)}'
            '${pending.intervalMonths == 1 ? l.perMonthLong : l.perMonths(pending.intervalMonths)}',
            style: AppTypography.subtitle.copyWith(fontSize: 12.5),
          ),
          const SizedBox(height: 6),
          Text(l.pendingBody,
              style: AppTypography.caption.copyWith(fontSize: 11.5)),
          if (pending.receiptPath != null) ...[
            const SizedBox(height: 4),
            Text('${l.receiptAttached} ✓',
                style: AppTypography.caption
                    .copyWith(fontSize: 11.5, color: AppColors.green)),
          ],
        ],
      ),
    );
  }
}

/// What the screen shows with no backend: his three tiers, at his prices.
MembershipOffers _demoOffers(BuildContext context) {
  final l = AppLocalizations.of(context);
  return MembershipOffers(
  coachName: 'Ahmed Khaled',
  plans: [
    MembershipPlan(
      id: 'demo-basic',
      coachId: 'demo-coach',
      name: 'Basic',
      priceMinor: 49900,
      intervalMonths: 1,
      description: l.planBasicDescription,
      sessionsPerMonth: 0,
      features: [l.planBasicFeatureOne, l.planBasicFeatureTwo],
    ),
    MembershipPlan(
      id: 'demo-pro',
      coachId: 'demo-coach',
      name: 'Pro',
      priceMinor: 129900,
      intervalMonths: 3,
      description: l.planProDescription,
      sessionsPerMonth: 4,
      features: [l.planProFeatureOne, l.planProFeatureTwo, l.planProFeatureThree],
    ),
    MembershipPlan(
      id: 'demo-elite',
      coachId: 'demo-coach',
      name: 'Elite',
      priceMinor: 249900,
      intervalMonths: 3,
      description: l.planEliteDescription,
      sessionsPerMonth: 12,
      features: [l.planEliteFeatureOne, l.planEliteFeatureTwo, l.planEliteFeatureThree],
    ),
  ],
  );
}
