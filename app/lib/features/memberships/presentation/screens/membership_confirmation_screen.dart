import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/services/document_picker.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/demo_badge.dart';
import '../../../../core/ui/widgets/receipt_picker.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/membership_plan.dart';

/// Choosing a tier, paying by transfer, and sending the receipt for review.
///
/// This screen never says "you are a member". It says the receipt was sent and
/// that someone has to approve it, because that is all that happened: the row is
/// pending, the money was verified by a human, and no gateway is involved.
class MembershipConfirmationScreen extends StatefulWidget {
  const MembershipConfirmationScreen({
    super.key,
    required this.plan,
    this.coachName,
    this.onPickDocument,
    this.onUploadReceipt,
    this.onSubmit,
    this.onSaved,
    this.demo = false,
  });

  final MembershipPlan plan;
  final String? coachName;

  /// Picks the receipt image. Null means nothing was chosen (he cancelled).
  final Future<PickedDocument?> Function()? onPickDocument;

  /// Stores the receipt and returns its path. Null in demo mode.
  final Future<String> Function(PickedDocument picked)? onUploadReceipt;

  /// Creates the pending subscription. Null in demo mode.
  final Future<void> Function(String receiptPath)? onSubmit;

  /// Runs once the receipt is really in, never in demo mode. It is where the
  /// notification permission is asked: the app now has something to tell him
  /// about, which is the only moment the ask has a reason behind it.
  final Future<void> Function()? onSaved;

  /// Demo mode picks and previews but writes nothing, and the screen says so.
  final bool demo;

  @override
  State<MembershipConfirmationScreen> createState() => _MembershipConfirmationScreenState();
}

class _MembershipConfirmationScreenState extends State<MembershipConfirmationScreen> {
  final _picker = const DocumentPicker();

  PickedDocument? _picked;
  String? _error;
  bool _busy = false;
  bool _sent = false;

  String get _periodLabel {
    final l = AppLocalizations.of(context);
    return widget.plan.isMonthly
        ? l.periodMonthly
        : l.periodMonths(widget.plan.intervalMonths);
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
    final picked = _picked;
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
        final path = await upload(picked);
        await submit(path);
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 34, 12, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(l.confirmMembershipTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.screenTitle
                            .copyWith(fontSize: 21, height: 0.95)),
                  ),
                  if (widget.demo) DemoBadge(text: l.demoBadge),
                ],
              ),
              const SizedBox(height: 20),
              _summary(l),
              const SizedBox(height: 14),
              _next(l),
              const SizedBox(height: 14),
              if (_sent) _waiting(l) else _receiptStep(l),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summary(AppLocalizations l) {
    final plan = widget.plan;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScriptText(plan.name,
              style: AppTypography.title.copyWith(fontSize: 22, letterSpacing: -0.4)),
          if (widget.coachName != null) ...[
            const SizedBox(height: 3),
            Text(AppLocalizations.of(context).withCoach(widget.coachName!),
                style: AppTypography.subtitle.copyWith(fontSize: 12.5)),
          ],
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.amountLabel,
                        style: AppTypography.label.copyWith(
                            fontSize: 10.5,
                            letterSpacing: 1.2,
                            color: AppColors.textMuted)),
                    const SizedBox(height: 4),
                    ScriptText(Formatters.egp(plan.priceMinor),
                        style: AppTypography.title
                            .copyWith(fontSize: 26, color: AppColors.red)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.periodLabel,
                        style: AppTypography.label.copyWith(
                            fontSize: 10.5,
                            letterSpacing: 1.2,
                            color: AppColors.textMuted)),
                    const SizedBox(height: 4),
                    Text(_periodLabel,
                        style: AppTypography.title.copyWith(fontSize: 17)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _next(AppLocalizations l) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.whatHappensNext,
              style: AppTypography.label.copyWith(
                  fontSize: 10.5, letterSpacing: 1.2, color: AppColors.textMuted)),
          const SizedBox(height: 10),
          _step(l, 1, l.nextStepTransfer),
          _step(l, 2, l.nextStepUpload),
          _step(l, 3, l.nextStepReview),
        ],
      ),
    );
  }

  Widget _step(AppLocalizations l, int n, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: AppColors.surfaceRaised, shape: BoxShape.circle),
            child: Text('$n',
                style: AppTypography.label.copyWith(fontSize: 10.5)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: AppTypography.subtitle.copyWith(fontSize: 12.5, height: 1.45)),
          ),
        ],
      ),
    );
  }

  Widget _receiptStep(AppLocalizations l) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.receiptSectionTitle,
            style: AppTypography.label.copyWith(
                fontSize: 10.5, letterSpacing: 1.2, color: AppColors.textMuted)),
        const SizedBox(height: 10),
        ReceiptPicker(
          onTap: _busy ? () {} : _pick,
          pickLabel: l.uploadReceiptLabel,
          busyLabel: l.readingReceipt,
          attachedLabel: l.receiptAttached,
          readyLabel: l.receiptReadyToSend,
          changeLabel: l.changeReceipt,
          thumbnail: _picked != null && _picked!.extension != 'pdf' ? _picked!.bytes : null,
          fileName: _picked?.name,
          picked: _picked != null,
          busy: _busy,
          error: _error,
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 48,
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _busy ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              disabledBackgroundColor: AppColors.surfaceRaised,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(_busy ? l.sendingRequest : l.sendForReview,
                style: AppTypography.label
                    .copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }

  Widget _waiting(AppLocalizations l) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x33E6171F)),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF7A1216), Color(0xFF3A0C0E), Color(0xFF141414)],
          stops: [0, 0.55, 1],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.hourglass_empty_rounded, size: 16, color: Colors.white),
              const SizedBox(width: 8),
              Text(l.waitingTitle,
                  style: AppTypography.label.copyWith(
                      fontSize: 11, letterSpacing: 1.1, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 10),
          Text(l.waitingBody,
              style: AppTypography.subtitle
                  .copyWith(fontSize: 13, height: 1.5, color: const Color(0xFFF3E3E3))),
          if (_picked != null) ...[
            const SizedBox(height: 10),
            Text('${l.receiptAttached}: ${_picked!.name}',
                style: AppTypography.caption.copyWith(fontSize: 11.5)),
          ],
          if (widget.demo) ...[
            const SizedBox(height: 12),
            Text(l.demoReceiptNote,
                style: AppTypography.caption
                    .copyWith(fontSize: 11.5, color: AppColors.gold)),
          ],
        ],
      ),
    );
  }
}
