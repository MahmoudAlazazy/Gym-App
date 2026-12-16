import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/services/document_picker.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/demo_badge.dart';
import '../../../../core/ui/widgets/coach_photo.dart';
import '../../../../core/ui/widgets/receipt_picker.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../domain/entities/membership_plan.dart';
import '../../domain/usecases/load_coach_plans.dart';
import '../../domain/usecases/load_membership_offers.dart';
import '../../../coaches/domain/entities/coach.dart';
import '../../../coaches/domain/usecases/load_coaches.dart';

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

  @override
  State<MembershipDetailScreen> createState() => _MembershipDetailScreenState();
}

class _MembershipDetailScreenState extends State<MembershipDetailScreen> {
  final _picker = const DocumentPicker();

  late List<MembershipPlan> _plans = widget.plans;
  late Coach? _coach = widget.coach;
  int _selected = 0;

  /// Tiers handed in are already an answer; nothing is being read.
  late bool _loaded = widget.plans.isNotEmpty;
  bool _failed = false;
  Object? _failure;

  PickedDocument? _picked;
  String? _error;
  bool _busy = false;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    _select(widget.initialPlanId);
    final coachId = widget.coachId;
    _readPending(coachId);
    _readCoach(coachId);
    final load = widget.loadPlans;
    if (load == null || coachId == null) return;
    _read(load, coachId);
  }

  /// Picks the tier the client tapped, and the best-value tier when he came
  /// from the section heading rather than from one row.
  void _select(String? planId) {
    final plans = _plans;
    if (plans.isEmpty) return;
    if (planId != null) {
      final index = plans.indexWhere((p) => p.id == planId);
      if (index >= 0) {
        _selected = index;
        return;
      }
    }
    var longest = 0;
    for (var i = 1; i < plans.length; i++) {
      if (plans[i].intervalMonths > plans[longest].intervalMonths) longest = i;
    }
    _selected = longest;
  }

  ActiveMembership? _active;

  void _readPending(String? coachId) {
    final load = widget.loadOffers;
    if (load == null || coachId == null) return;
    load().then((offers) {
      if (!mounted) return;
      final active = offers.active;
      if (active != null && active.coachId == coachId && active.id != null) {
        setState(() => _active = active);
      }
      final pending = offers.pending;
      if (pending == null || pending.coachId != coachId) return;
      setState(() => _sent = true);
    }).catchError((Object _) {
      // A read that fails says nothing about his request: the screen keeps the
      // state it opened in rather than claiming the request is gone.
    });
  }

  /// The coach above his tiers. A read that fails leaves the row with the name
  /// the caller passed, rather than an empty frame.
  void _readCoach(String? coachId) {
    final load = widget.loadCoach;
    if (load == null || coachId == null || _coach != null) return;
    load(coachId).then((coach) {
      if (!mounted || coach == null) return;
      setState(() => _coach = coach);
    }).catchError((Object _) {
      // Nothing to say: the header keeps the name it was opened with.
    });
  }

  void _read(LoadCoachPlans load, String coachId) {
    load(coachId).then((plans) {
      if (!mounted) return;
      setState(() {
        _plans = plans;
        _loaded = true;
        _select(widget.initialPlanId);
      });
    }).catchError((Object error) {
      if (!mounted) return;
      setState(() {
        _plans = const [];
        _loaded = true;
        _failed = true;
        _failure = error;
      });
    });
  }

  void _retry() {
    final load = widget.loadPlans;
    final coachId = widget.coachId;
    if (load == null || coachId == null) return;
    setState(() {
      _failed = false;
      _loaded = false;
      _failure = null;
    });
    _read(load, coachId);
  }

  MembershipPlan? get _plan {
    final plans = _plans;
    if (plans.isEmpty || _selected >= plans.length) return null;
    return plans[_selected];
  }

  Future<void> _pick() async {
    setState(() => _error = null);
    try {
      final picked = widget.onPickDocument == null
          ? await _picker.pick()
          : await widget.onPickDocument!();
      if (picked == null) return;
      setState(() => _picked = picked);
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _submit() async {
    final plan = _plan;
    final picked = _picked;
    if (plan == null) return;
    if (picked == null) {
      setState(() => _error = AppLocalizations.of(context).receiptRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!widget.demo) {
        final upload = widget.onUploadReceipt;
        final submit = widget.onSubmit;
        if (upload == null || submit == null) {
          throw StateError('this screen was built without a way to save');
        }
        // The receipt goes up first: a pending row that points at nothing
        // would put an empty receipt in front of the coach.
        final path = await upload(picked);
        await submit(plan, path);
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        _sent = true;
      });
      await widget.onSaved?.call();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '${AppLocalizations.of(context).submitFailed} $e';
      });
    }
  }

  String _period(MembershipPlan plan) {
    final l = AppLocalizations.of(context);
    return plan.isMonthly
        ? l.periodMonthly
        : l.periodMonths(plan.intervalMonths);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final held = _active;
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
                  if (_sent) ...[_sentBanner(l), const SizedBox(height: 16)],
                  Text(l.membershipChooseTier,
                      style: AppTypography.title.copyWith(fontSize: 15)),
                  const SizedBox(height: 10),
                  ..._tiers(l),
                  if (held == null) ...[
                    const SizedBox(height: 10),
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
    final coach = _coach;
    final name = coach?.displayName ?? widget.coachName;
    final specialty = coach?.specialty ?? coach?.headline;
    final rating = coach?.rating;
    final reviews = coach?.reviewsCount ?? 0;
    return Row(
      children: [
        ClipOval(
          child: SizedBox(
            width: 52,
            height: 52,
            child: CoachPhoto(
              url: coach?.avatarUrl,
              placeholder: Container(color: AppColors.surfaceAlt),
              fallback: Container(
                color: AppColors.surfaceAlt,
                child: const Icon(Icons.person_outline,
                    size: 24, color: AppColors.textSecondary),
              ),
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (name != null)
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title.copyWith(fontSize: 17)),
              if (specialty != null || (rating != null && reviews > 0)) ...[
                const SizedBox(height: 3),
                Row(
                  children: [
                    if (specialty != null)
                      Flexible(
                        child: Text(specialty,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                                fontSize: 11.5, color: AppColors.textDim)),
                      ),
                    if (rating != null && reviews > 0) ...[
                      if (specialty != null) const SizedBox(width: 8),
                      const Icon(Icons.star_rounded,
                          size: 13, color: AppColors.gold),
                      const SizedBox(width: 3),
                      Text(rating.toStringAsFixed(1),
                          style: AppTypography.caption.copyWith(
                              fontSize: 11.5, color: AppColors.textSecondary)),
                      const SizedBox(width: 3),
                      Text(l.membershipReviews(reviews),
                          style: AppTypography.caption.copyWith(
                              fontSize: 11, color: AppColors.textDim)),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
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
                style: AppTypography.title.copyWith(fontSize: 17)),
          ),
          SizedBox(
            width: 44,
            child: widget.demo
                ? Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: DemoBadge(text: l.demoBadge),
                  )
                : null,
          ),
        ],
      ),
    );
  }

  List<Widget> _tiers(AppLocalizations l) {
    if (!_loaded) {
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
    if (_plans.isEmpty) {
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
              Icon(_failed ? Icons.cloud_off_rounded : Icons.sell_outlined,
                  size: 20,
                  color: _failed ? AppColors.red : AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(_failed ? _failureText(l) : l.plansEmpty,
                    style: AppTypography.bodyText
                        .copyWith(fontSize: 13, height: 1.35)),
              ),
              if (_failed && widget.loadPlans != null && widget.coachId != null)
                GestureDetector(
                  onTap: _retry,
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
    for (var i = 1; i < _plans.length; i++) {
      if (_plans[i].intervalMonths > _plans[longest].intervalMonths)
        longest = i;
    }
    final active = _active;
    return [
      for (var i = 0; i < _plans.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _TierCard(
            key: ValueKey('tier-${_plans[i].id}'),
            plan: _plans[i],
            period: _period(_plans[i]),
            selected: i == _selected,
            bestValue: _plans.length > 1 && i == longest,
            held: active != null &&
                active.intervalMonths == _plans[i].intervalMonths,
            renewsOn: active?.intervalMonths == _plans[i].intervalMonths
                ? active?.renewsOn
                : null,
            // The tier he holds is marked, not offered; the others are the
            // choice, and after the request is sent there is nothing left to
            // choose.
            actionLabel: _plans.length < 2 ||
                    (active != null &&
                        active.intervalMonths == _plans[i].intervalMonths)
                ? null
                : l.membershipSelect,
            onAction: _plans.length < 2 ||
                    (active != null &&
                        active.intervalMonths == _plans[i].intervalMonths) ||
                    _sent ||
                    _busy
                ? null
                : () => setState(() => _selected = i),
          ),
        ),
    ];
  }

  /// An ended session and a read that failed are two different answers.
  String _failureText(AppLocalizations l) {
    final error = _failure;
    return error is AppException && error.isSessionExpired
        ? l.plansSessionExpired
        : l.plansFailed;
  }

  Widget _receipt(AppLocalizations l) {
    return ReceiptPicker(
      onTap: _sent || _busy ? () {} : _pick,
      pickLabel: l.uploadReceiptLabel,
      hint: l.membershipReceiptHint,
      actionLabel: _sent ? null : l.membershipChooseFile,
      busyLabel: l.readingReceipt,
      attachedLabel: l.receiptAttached,
      readyLabel: _sent ? l.membershipUploaded : l.receiptReadyToSend,
      changeLabel: _sent ? null : l.changeReceipt,
      thumbnail: _picked != null && _picked!.extension != 'pdf'
          ? _picked!.bytes
          : null,
      fileName: _picked?.name ?? (_sent ? l.membershipUploaded : null),
      picked: _picked != null || _sent,
      busy: _busy,
      error: _error,
    );
  }

  Widget _sendButton(AppLocalizations l) {
    final label = _sent
        ? l.membershipRequestSent
        : _busy
            ? l.sendingRequest
            : l.membershipSendRequest;
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _sent || _busy ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.red,
          disabledBackgroundColor:
              _sent ? AppColors.surfaceInset : AppColors.surfaceRaised,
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

/// One tier as a row: its icon and name, its price beside the name, its period
/// under it, what it includes in two ticked columns, and the one action that
/// belongs to it. The tier he holds is bordered and carries the way out.
class _TierCard extends StatelessWidget {
  const _TierCard({
    super.key,
    required this.plan,
    required this.period,
    required this.selected,
    required this.bestValue,
    required this.held,
    required this.renewsOn,
    required this.actionLabel,
    required this.onAction,
  });

  final MembershipPlan plan;
  final String period;
  final bool selected;
  final bool bestValue;
  final bool held;
  final DateTime? renewsOn;
  final String? actionLabel;
  final VoidCallback? onAction;

  IconData get _icon {
    if (plan.intervalMonths >= 12) return Icons.diamond_outlined;
    if (plan.intervalMonths <= 1) return Icons.calendar_month_outlined;
    return Icons.workspace_premium_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // The tier's name and features in the language this build speaks.
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final renews = renewsOn;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: held
              ? AppColors.red
              : selected
                  ? const Color(0x66E6171F)
                  : AppColors.hairline,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Icon(_icon,
                          size: 16,
                          color:
                              held ? AppColors.red : AppColors.textSecondary),
                    ),
                    const SizedBox(width: 9),
                    // The name owns the space the price leaves, and it wraps
                    // rather than being cut to a letter.
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(plan.nameFor(arabic),
                                    maxLines: 2,
                                    style: AppTypography.title
                                        .copyWith(fontSize: 16)),
                              ),
                              if (bestValue) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: const Color(0x29FF3B3B),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(l.bestValue,
                                      style: AppTypography.label.copyWith(
                                          fontSize: 9.5, color: AppColors.red)),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 1),
                          Text(period,
                              style: AppTypography.caption.copyWith(
                                  fontSize: 11, color: AppColors.textDim)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(plan.priceTextIn(AppLocalizations.of(context).localeName.startsWith('ar')),
                        style: AppTypography.title.copyWith(
                            fontSize: 15.5,
                            color:
                                held ? AppColors.red : AppColors.textPrimary)),
                  ],
                ),
                if (held && renews != null) ...[
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      const Icon(Icons.verified_outlined,
                          size: 13, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Text(
                          '${l.membershipRenewsOn} ${renews.day}/${renews.month}/${renews.year}',
                          style: AppTypography.caption.copyWith(
                              fontSize: 11.5, color: AppColors.textSecondary)),
                    ],
                  ),
                ],
                if (plan.featuresFor(arabic).isNotEmpty) ...[
                  const SizedBox(height: 9),
                  _FeatureGrid(features: plan.featuresFor(arabic)),
                ],
                if (actionLabel != null) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: GestureDetector(
                      onTap: onAction,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 13, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                              color: held
                                  ? const Color(0x66E6171F)
                                  : AppColors.hairlineStrong),
                        ),
                        child: Text(actionLabel!,
                            style: AppTypography.label.copyWith(
                                fontSize: 12,
                                color: held
                                    ? AppColors.red
                                    : AppColors.textPrimary)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (held)
            Positioned(
              top: -9,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                    color: AppColors.red,
                    borderRadius: BorderRadius.circular(7)),
                child: Text(l.membershipSelected,
                    style: AppTypography.label
                        .copyWith(fontSize: 10, fontWeight: FontWeight.w700)),
              ),
            ),
        ],
      ),
    );
  }
}

/// The tier's inclusions in two columns, each with its tick. A single inclusion
/// takes the whole width instead of a half-empty row.
class _FeatureGrid extends StatelessWidget {
  const _FeatureGrid({required this.features});

  final List<String> features;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < features.length; i += 2) {
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _Feature(text: features[i])),
            const SizedBox(width: 10),
            Expanded(
              child: i + 1 < features.length
                  ? _Feature(text: features[i + 1])
                  : const SizedBox(),
            ),
          ],
        ),
      ));
    }
    return Column(children: rows);
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_rounded, size: 14, color: AppColors.greenBright),
        const SizedBox(width: 5),
        Expanded(
          child: Text(text,
              style: AppTypography.caption
                  .copyWith(fontSize: 11.5, color: AppColors.textSecondary)),
        ),
      ],
    );
  }
}
