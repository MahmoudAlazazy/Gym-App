import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/services/document_picker.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/demo_badge.dart';
import '../../../../core/ui/widgets/receipt_picker.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../domain/entities/membership_plan.dart';
import '../../domain/usecases/load_coach_plans.dart';
import '../../domain/usecases/load_membership_offers.dart';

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
    this.plans = const [],
    this.loadPlans,
    this.loadOffers,
    this.initialPlanId,
    this.onPickDocument,
    this.onUploadReceipt,
    this.onSubmit,
    this.onSaved,
    this.onCancel,
    this.demo = false,
  });

  /// The coach who sells these tiers. Null in a golden, which passes [plans].
  final String? coachId;

  /// His full name, as the profile shows it.
  final String? coachName;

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
  final Future<void> Function(MembershipPlan plan, String receiptPath)? onSubmit;

  /// Runs once the request is really in, never in demo mode. It is where the
  /// notification permission is asked: the app now has something to tell him
  /// about, which is the only moment the ask has a reason behind it.
  final Future<void> Function()? onSaved;

  /// Demo mode picks and previews but writes nothing, and the screen says so.
  /// Cancels the membership he holds, by its id. Null in a golden or with no
  /// backend, which is also what hides the cancel action.
  final Future<void> Function(String id)? onCancel;

  final bool demo;

  @override
  State<MembershipDetailScreen> createState() => _MembershipDetailScreenState();
}

class _MembershipDetailScreenState extends State<MembershipDetailScreen> {
  final _picker = const DocumentPicker();

  late List<MembershipPlan> _plans = widget.plans;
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
  bool _canceling = false;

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

  /// Cancelling ends the membership now, not at the end of the period, so the
  /// dialog says exactly that before it asks.
  Future<void> _confirmCancel() async {
    final active = _active;
    final cancel = widget.onCancel;
    if (active == null || active.id == null || cancel == null) return;
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(l.membershipCancelTitle,
            style: AppTypography.label.copyWith(fontSize: 16)),
        content: Text(l.membershipCancelBody, style: AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.cancel, style: AppTypography.label.copyWith(fontSize: 13)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.membershipCancelConfirm,
                style: AppTypography.label.copyWith(fontSize: 13, color: AppColors.red)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _canceling = true);
    try {
      await cancel(active.id!);
      if (!mounted) return;
      setState(() {
        _canceling = false;
        _active = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _canceling = false;
        _error = AppLocalizations.of(context).membershipCancelFailed;
      });
    }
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
    return plan.isMonthly ? l.periodMonthly : l.periodMonths(plan.intervalMonths);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _header(l),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                children: [
                  if (widget.coachName != null)
                    Text(l.withCoach(widget.coachName!),
                        style: AppTypography.subtitle
                            .copyWith(fontSize: 12.5, color: AppColors.textDim)),
                  if (widget.coachName != null) const SizedBox(height: 16),
                  if (_active != null) ...[_activeCard(l), const SizedBox(height: 18)],
                  if (_sent) ...[_sentBanner(l), const SizedBox(height: 18)],
                  Text(l.membershipChooseTier,
                      style: AppTypography.title.copyWith(fontSize: 15)),
                  const SizedBox(height: 10),
                  ..._tiers(l),
                  const SizedBox(height: 8),
                  Text(l.membershipTransferReceipt,
                      style: AppTypography.title.copyWith(fontSize: 15)),
                  const SizedBox(height: 10),
                  _receipt(l),
                  const SizedBox(height: 22),
                  _sendButton(l),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The membership he already holds with this coach, and the one way out of it.
  ///
  /// The row is red and the dialog spells the cost out, because cancelling ends
  /// the membership the moment the server is told: the days he paid for do not
  /// carry over.
  Widget _activeCard(AppLocalizations l) {
    final active = _active!;
    final renews = active.renewsOn;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0x14E6171F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x55E6171F)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.membershipHeldTitle, style: AppTypography.title.copyWith(fontSize: 15)),
          const SizedBox(height: 6),
          ScriptText(active.planName,
              style: AppTypography.title.copyWith(fontSize: 17, color: AppColors.red)),
          if (renews != null) ...[
            const SizedBox(height: 4),
            Text('${l.membershipRenewsOn} ${renews.day}/${renews.month}/${renews.year}',
                style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.textDim)),
          ],
          if (widget.onCancel != null) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _canceling ? null : _confirmCancel,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x66E6171F)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_canceling)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red),
                      )
                    else
                      const Icon(Icons.person_off_outlined, size: 18, color: AppColors.red),
                    const SizedBox(width: 8),
                    Text(l.membershipCancel, style: AppTypography.label.copyWith(fontSize: 13, color: AppColors.red)),
                  ],
                ),
              ),
            ),
          ],
        ],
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
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red),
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
                  size: 20, color: _failed ? AppColors.red : AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(_failed ? _failureText(l) : l.plansEmpty,
                    style: AppTypography.bodyText.copyWith(fontSize: 13, height: 1.35)),
              ),
              if (_failed && widget.loadPlans != null && widget.coachId != null)
                GestureDetector(
                  onTap: _retry,
                  child: Text(l.retry,
                      style: AppTypography.label.copyWith(fontSize: 12.5, color: AppColors.red)),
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
      if (_plans[i].intervalMonths > _plans[longest].intervalMonths) longest = i;
    }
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
            // After the request is sent the tiers are a record of what he asked
            // for, not a choice he can still change on this screen, and a coach
            // with a single tier has nothing to choose between.
            onTap: _sent || _busy || _plans.length < 2
                ? null
                : () => setState(() => _selected = i),
          ),
        ),
    ];
  }

  /// An ended session and a read that failed are two different answers.
  String _failureText(AppLocalizations l) {
    final error = _failure;
    return error is AppException && error.isSessionExpired ? l.plansSessionExpired : l.plansFailed;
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
      thumbnail: _picked != null && _picked!.extension != 'pdf' ? _picked!.bytes : null,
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
      height: 50,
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(label,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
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
          const Icon(Icons.hourglass_top_rounded, size: 20, color: AppColors.gold),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.membershipRequestSentBody,
                    style: AppTypography.subtitle
                        .copyWith(fontSize: 12.5, height: 1.45, color: AppColors.textSecondary)),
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

/// One tier, with everything the API returns for it: name, duration, price and
/// the plan's own inclusions. A plan with no features shows no feature lines.
class _TierCard extends StatelessWidget {
  const _TierCard({
    super.key,
    required this.plan,
    required this.period,
    required this.selected,
    required this.bestValue,
    this.onTap,
  });

  final MembershipPlan plan;
  final String period;
  final bool selected;
  final bool bestValue;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: selected ? AppColors.red : AppColors.hairline,
              width: selected ? 1.5 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The name owns the space the price leaves, and the pill sits right
            // after it: a name never gets squeezed to one letter per line.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(plan.name,
                            maxLines: 2,
                            style: AppTypography.title.copyWith(fontSize: 14.5)),
                      ),
                      if (bestValue) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                              color: AppColors.red, borderRadius: BorderRadius.circular(20)),
                          child: Text(l.bestValue,
                              style: const TextStyle(
                                  fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white)),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(plan.priceText,
                    style: AppTypography.title.copyWith(fontSize: 16)),
              ],
            ),
            const SizedBox(height: 2),
            Text(period,
                style: AppTypography.subtitle.copyWith(fontSize: 11.5, color: AppColors.textDim)),
            for (final feature in plan.features)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_rounded, size: 14, color: AppColors.green),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(feature,
                          style: AppTypography.subtitle
                              .copyWith(fontSize: 11.5, color: AppColors.textSecondary)),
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
