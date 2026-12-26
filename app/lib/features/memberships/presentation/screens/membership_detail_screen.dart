import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/services/document_picker.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/receipt_picker.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../domain/entities/client_plan_access.dart';
import '../../domain/entities/membership_plan.dart';
import '../../domain/usecases/load_coach_plans.dart';
import '../../domain/usecases/load_membership_offers.dart';
import '../../../coaches/domain/entities/coach.dart';
import '../../../coaches/domain/usecases/load_coaches.dart';
import '../membership_detail_controller.dart';
import '../widgets/membership_tier_card.dart';
import '../widgets/payment_destinations_list.dart';

/// One coach's memberships: pick a tier, attach the transfer receipt, send it.
///
/// This screen never says "you are a member". After a send it says the request
/// went to the coach and that he checks the transfer, because that is all that
/// happened: the row is pending until a human approves it.
///
/// The tiers carry their own detail, read from the API for this coach. A plan
/// with no features shows none: nothing here is invented to fill a card.
class MembershipDetailScreen extends StatefulWidget {
  const MembershipDetailScreen({
    super.key,
    this.coachId,
    this.coachName,
    this.coach,
    this.plans = const [],
    this.loadPlans,
    this.loadCoach,
    this.loadOffers,
    this.initialPlanId,
    this.onPickDocument,
    this.onUploadReceipt,
    this.onSubmit,
    this.onSaved,
    this.loadPaymentDestinations,
    this.demo = false,
  });

  /// The coach who sells these tiers. Null in a golden, which passes [plans].
  final String? coachId;

  /// His full name, as the profile shows it.
  final String? coachName;

  /// The coach himself, when the caller already read him: his photo, his
  /// specialty and his rating are shown above his tiers.
  final Coach? coach;

  /// Reads the coach when the caller only had his id. Null in a golden.
  final LoadCoach? loadCoach;

  /// Tiers already in hand, so a golden or a test needs no network.
  final List<MembershipPlan> plans;

  /// Reads this coach's tiers. Null in a golden.
  final LoadCoachPlans? loadPlans;

  /// Reads what he already asked for. A request that is still pending puts this
  /// screen back in its sent state when he returns, instead of offering him the
  /// same tiers as if he had never sent anything.
  final LoadMembershipOffers? loadOffers;

  /// The tier whose row was tapped on the profile, picked when it is here.
  final String? initialPlanId;

  /// Picks the receipt. Null means the screen's own document picker is used.
  final Future<PickedDocument?> Function()? onPickDocument;

  /// Stores the receipt and returns its path. Null in demo mode.
  final Future<String> Function(PickedDocument picked)? onUploadReceipt;

  /// Creates the pending subscription for the chosen tier. Null in demo mode.
  final Future<void> Function(MembershipPlan plan, String receiptPath)?
      onSubmit;

  /// Runs once the request is really in, never in demo mode. It is where the
  /// notification permission is asked: the app now has something to tell him
  /// about, which is the only moment the ask has a reason behind it.
  final Future<void> Function()? onSaved;

  /// Demo mode picks and previews but writes nothing, and the screen says so.
  /// The client is not offered a way to end a membership from here: the page
  /// sells a tier and sends a receipt, and nothing else.
  final bool demo;

  /// Where the money is sent, read from the admin's settings. Null in a build
  /// with no API: the screen then shows the receipt step alone rather than an
  /// empty list that looks like the admin forgot.
  final Future<List<PaymentDestination>> Function()? loadPaymentDestinations;

  @override
  State<MembershipDetailScreen> createState() => _MembershipDetailScreenState();
}

class _MembershipDetailScreenState extends State<MembershipDetailScreen> {
  late final MembershipDetailController _page = MembershipDetailController(
    plans: widget.plans,
    coach: widget.coach,
    initialPlanId: widget.initialPlanId,
    coachId: widget.coachId,
    loadPlans: widget.loadPlans,
    loadOffers: widget.loadOffers,
    loadCoach: widget.loadCoach,
    picker: const DocumentPicker(),
    onPickDocument: widget.onPickDocument,
    demo: widget.demo,
    onUploadReceipt: widget.onUploadReceipt,
    onSubmit: widget.onSubmit,
    onSaved: widget.onSaved,
  );

  List<PaymentDestination> _destinations = const [];

  @override
  void initState() {
    super.initState();
    _page.start();
    _loadDestinations();
  }

  Future<void> _loadDestinations() async {
    final load = widget.loadPaymentDestinations;
    if (load == null) return;
    try {
      final rows = await load();
      if (!mounted) return;
      setState(() => _destinations = rows);
    } catch (_) {
      // A missing list is not a broken page: the receipt step still works.
    }
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  String _period(MembershipPlan plan) {
    final l = AppLocalizations.of(context);
    return plan.isMonthly
        ? l.periodMonthly
        : l.periodMonths(plan.intervalMonths);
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
    final held = _page.active;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _header(l),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                children: [
                  _coachRow(l),
                  const SizedBox(height: 18),
                  if (_page.sent) ...[
                    _sentBanner(l),
                    const SizedBox(height: 16)
                  ],
                  Text(l.membershipChooseTier,
                      style: AppTypography.title.copyWith(fontSize: 15)),
                  const SizedBox(height: 10),
                  ..._tiers(l),
                  if (held == null) ...[
                    const SizedBox(height: 10),
                    if (_destinations.isNotEmpty) ...[
                      PaymentDestinationsList(destinations: _destinations),
                      const SizedBox(height: 14),
                    ],
                    Text(l.membershipTransferReceipt,
                        style: AppTypography.title.copyWith(fontSize: 15)),
                    const SizedBox(height: 10),
                    _receipt(l),
                    const SizedBox(height: 10),
                    Text(l.nextStepTransfer,
                        style: AppTypography.caption
                            .copyWith(fontSize: 11, color: AppColors.textDim)),
                    const SizedBox(height: 2),
                    Text(l.nextStepUpload,
                        style: AppTypography.caption
                            .copyWith(fontSize: 11, color: AppColors.textDim)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      // The one button the page is for. A client who holds a membership cancels
      // it from his own tier's row instead, so there is nothing to send.
      bottomNavigationBar: held == null ? _bottomBar(l) : null,
    );
  }

  /// Who sells these tiers: his photo, his name, and what the directory holds
  /// beside them. A field he has not filled in is left out, never made up.
  Widget _coachRow(AppLocalizations l) {
    final coach = _page.coach;
    final name = coach?.displayName ?? widget.coachName;
    if (name == null) return const SizedBox.shrink();
    return Text(l.withCoach(name),
        style: AppTypography.subtitle
            .copyWith(fontSize: 14, color: AppColors.textDim));
  }

  /// The send button, fixed under the page so the tiers can scroll past it.
  Widget _bottomBar(AppLocalizations l) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(
          color: AppColors.navBackground,
          border: Border(top: BorderSide(color: AppColors.hairline)),
        ),
        child: _sendButton(l),
      ),
    );
  }

  /// The title sits below the status bar with room above it, and the page
  /// starts under a hairline instead of under the title.
  Widget _header(AppLocalizations l) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 34, 8, 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      // The badge is wider than the 44pt slot the back chevron needs, and a
      // fixed slot squeezed it until it broke mid-word ("DEM / O - / not").
      // It now takes the width its own words need, the title stays on one
      // line, and the two never sit on top of each other.
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: BackChevron(onTap: () => Navigator.of(context).maybePop()),
            ),
          ),
          Expanded(
            child: Text(l.membershipDetailTitle,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title.copyWith(fontSize: 17)),
          ),
          // The demo badge is gone from this header at the owner's request. The
          // slot stays so the title keeps the centre it always had.
          const SizedBox(width: 44),
        ],
      ),
    );
  }

  List<Widget> _tiers(AppLocalizations l) {
    if (!_page.loaded) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 26),
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.red),
            ),
          ),
        ),
      ];
    }
    if (_page.plans.isEmpty) {
      return [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Row(
            children: [
              Icon(_page.failed ? Icons.cloud_off_rounded : Icons.sell_outlined,
                  size: 20,
                  color:
                      _page.failed ? AppColors.red : AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(_page.failed ? _failureText(l) : l.plansEmpty,
                    style: AppTypography.bodyText
                        .copyWith(fontSize: 13, height: 1.35)),
              ),
              if (_page.failed &&
                  widget.loadPlans != null &&
                  widget.coachId != null)
                GestureDetector(
                  onTap: _page.retry,
                  child: Text(l.retry,
                      style: AppTypography.label
                          .copyWith(fontSize: 12.5, color: AppColors.red)),
                ),
            ],
          ),
        ),
      ];
    }
    // The longest interval is the coach's own best-value tier, and it is the one
    // the card marks. Nothing is marked when there is only one tier to buy.
    var longest = 0;
    for (var i = 1; i < _page.plans.length; i++) {
      if (_page.plans[i].intervalMonths > _page.plans[longest].intervalMonths)
        longest = i;
    }
    final active = _page.active;
    return [
      for (var i = 0; i < _page.plans.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: MembershipTierCard(
            key: ValueKey('tier-${_page.plans[i].id}'),
            plan: _page.plans[i],
            period: _period(_page.plans[i]),
            selected: i == _page.selected,
            bestValue: _page.plans.length > 1 && i == longest,
            held: active != null &&
                active.intervalMonths == _page.plans[i].intervalMonths,
            renewsOn: active?.intervalMonths == _page.plans[i].intervalMonths
                ? active?.renewsOn
                : null,
            // Choosing a tier is a tap on the card itself: the card carries no
            // button of its own.
            onTap: _page.plans.length < 2 ||
                    (active != null &&
                        active.intervalMonths ==
                            _page.plans[i].intervalMonths) ||
                    _page.sent ||
                    _page.busy
                ? null
                : () => _page.choose(i),
          ),
        ),
    ];
  }

  /// An ended session and a read that failed are two different answers.
  String _failureText(AppLocalizations l) {
    final error = _page.failure;
    return error is AppException && error.isSessionExpired
        ? l.plansSessionExpired
        : l.plansFailed;
  }

  Widget _receipt(AppLocalizations l) {
    return ReceiptPicker(
      onTap: _page.sent || _page.busy ? () {} : _page.pick,
      pickLabel: l.uploadReceiptLabel,
      hint: l.membershipReceiptHint,
      actionLabel: _page.sent ? null : l.membershipChooseFile,
      busyLabel: l.readingReceipt,
      attachedLabel: l.receiptAttached,
      readyLabel: _page.sent ? l.membershipUploaded : l.receiptReadyToSend,
      changeLabel: _page.sent ? null : l.changeReceipt,
      thumbnail: _page.picked != null && _page.picked!.extension != 'pdf'
          ? _page.picked!.bytes
          : null,
      fileName:
          _page.picked?.name ?? (_page.sent ? l.membershipUploaded : null),
      picked: _page.picked != null || _page.sent,
      busy: _page.busy,
      error: _page.error,
    );
  }

  Widget _sendButton(AppLocalizations l) {
    final label = _page.sent
        ? l.membershipRequestSent
        : _page.busy
            ? l.sendingRequest
            : l.membershipSendRequest;
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _page.sent || _page.busy ? null : () => _page.submit(l),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.red,
          disabledBackgroundColor:
              _page.sent ? AppColors.surfaceInset : AppColors.surfaceRaised,
          foregroundColor: Colors.white,
          disabledForegroundColor: AppColors.textDim,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Text(label,
            style:
                const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _sentBanner(AppLocalizations l) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.hourglass_top_rounded,
              size: 20, color: AppColors.gold),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.membershipRequestSentBody,
                    style: AppTypography.subtitle.copyWith(
                        fontSize: 12.5,
                        height: 1.45,
                        color: AppColors.textSecondary)),
                if (widget.demo) ...[
                  const SizedBox(height: 8),
                  Text(l.demoReceiptNote,
                      style: AppTypography.caption
                          .copyWith(fontSize: 11.5, color: AppColors.gold)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
