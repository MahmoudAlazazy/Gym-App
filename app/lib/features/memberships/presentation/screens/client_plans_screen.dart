import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../domain/entities/client_plan_access.dart';
import '../../domain/entities/membership_plan.dart';
import '../widgets/membership_card.dart';
import '../widgets/payment_destinations_list.dart';
import '../../data/datasources/api_client_plan_source.dart';

/// The plans a client with no coach can buy, and the trial that comes before them.
///
/// The card is [MembershipCard] — the same widget the coach profile draws — so a
/// change to one is a change to both and the two can never drift. Nothing here
/// prices a plan or counts a trial down: the API answers both, and this screen
/// draws the answer.
class ClientPlansScreen extends StatefulWidget {
  const ClientPlansScreen({super.key, required this.source});

  final ApiClientPlanSource source;

  @override
  State<ClientPlansScreen> createState() => _ClientPlansScreenState();
}

class _ClientPlansScreenState extends State<ClientPlansScreen> {
  ClientPlanPage? _page;
  String? _error;
  String? _selectedId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final page = await widget.source.read();
      if (!mounted) return;
      setState(() {
        _page = page;
        _error = null;
        _selectedId ??= page.plans.isEmpty ? null : page.plans.first.id;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    }
  }

  Future<void> _subscribe() async {
    final planId = _selectedId;
    if (planId == null || _busy) return;
    setState(() => _busy = true);
    try {
      final page = await widget.source.subscribe(planId);
      if (!mounted) return;
      setState(() {
        _page = page;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.toString();
      });
    }
  }

  /// A platform plan drawn by the coach profile's own card.
  MembershipPlan _asCardPlan(ClientPlan plan) => MembershipPlan(
        id: plan.id,
        // A platform plan has no coach. The card never reads it; the field is
        // there because a coach's plan always has one.
        coachId: '',
        name: plan.name,
        priceMinor: plan.priceMinor,
        intervalMonths: plan.intervalMonths,
        description: plan.description,
        features: plan.features,
        nameAr: plan.nameAr,
        featuresAr: plan.featuresAr,
      );

  String _period(ClientPlan plan, AppLocalizations l) => plan.intervalMonths == 1
      ? l.periodMonthly
      : l.periodMonths(plan.intervalMonths);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final page = _page;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(l.clientPlansTitle, style: AppTypography.title),
      ),
      body: page == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator(color: AppColors.red)
                  : Text(_error!, style: AppTypography.subtitle),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Text(l.clientPlansHeading, style: AppTypography.screenTitle),
                const SizedBox(height: 6),
                Text(l.clientPlansSubtitle, style: AppTypography.subtitle),
                if (page.access.trialRunning) ...[
                  const SizedBox(height: 16),
                  _TrialBanner(text: page.access.trialText(arabic)),
                ],
                if (page.access.requiresPlan) ...[
                  const SizedBox(height: 16),
                  _LockedNotice(text: l.clientPlansTrialEnded),
                ],
                const SizedBox(height: 20),
                for (final plan in page.plans) ...[
                  MembershipCard(
                    plan: _asCardPlan(plan),
                    period: _period(plan, l),
                    selected: plan.id == _selectedId,
                    onTap: () => setState(() => _selectedId = plan.id),
                  ),
                  const SizedBox(height: 14),
                ],
                if (page.plans.isEmpty)
                  Text(l.clientPlansEmpty, style: AppTypography.subtitle),
                const SizedBox(height: 10),
                if (page.plans.isNotEmpty)
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.red),
                      onPressed: _busy ? null : _subscribe,
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(l.clientPlansSubscribe, style: AppTypography.title.copyWith(fontSize: 15)),
                    ),
                  ),
                if (page.destinations.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  PaymentDestinationsList(destinations: page.destinations),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: AppTypography.subtitle.copyWith(color: AppColors.red)),
                ],
              ],
            ),
    );
  }
}

class _TrialBanner extends StatelessWidget {
  const _TrialBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.redGlow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.red.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, size: 18, color: AppColors.red),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppTypography.title.copyWith(fontSize: 13.5))),
        ],
      ),
    );
  }
}

class _LockedNotice extends StatelessWidget {
  const _LockedNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairlineStrong),
      ),
      child: Text(text, style: AppTypography.subtitle),
    );
  }
}
