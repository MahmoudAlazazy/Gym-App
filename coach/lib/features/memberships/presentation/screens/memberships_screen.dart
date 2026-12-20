import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_header.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/coach_subscription.dart';
import '../memberships_cubit.dart';

/// Who holds a membership with him and what it pays.
///
/// The club takes the transfer and reviews the receipt, so there is nothing to
/// approve here: this is the coach's view of the same memberships the client
/// app shows him from the other side.
class MembershipsScreen extends StatefulWidget {
  const MembershipsScreen({super.key, this.controller});

  final MembershipsCubit? controller;

  @override
  State<MembershipsScreen> createState() => _MembershipsScreenState();
}

class _MembershipsScreenState extends State<MembershipsScreen> {
  MembershipsCubit? _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller;
  }

  /// Same as the tiers screen: pushed bare, so it finds its cubit in the scope,
  /// and that lookup belongs after `initState`.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final repo = AppScope.of(context).memberships;
    if (repo == null) return;
    _controller = MembershipsCubit(repo);
    _controller!.loadMemberships();
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return _body(context, null);
    return BlocBuilder<MembershipsCubit, MembershipsState>(
        bloc: controller, builder: (_, __) => _body(context, controller));
  }

  Widget _body(BuildContext context, MembershipsCubit? controller) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: CoachHeader(eyebrow: l.navProfile, title: l.membershipsTitle),
            ),
            Expanded(child: _content(context, l, controller)),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, AppLocalizations l, MembershipsCubit? controller) {
    if (controller == null) {
      return Center(
        child: EmptyState(
          icon: Icons.credit_card_outlined,
          title: l.membershipsTitle,
          body: l.membershipsNotConnected,
        ),
      );
    }
    final subscriptions = controller.subscriptions;
    if (controller.hasFailed && subscriptions.isEmpty) {
      return Center(
        child: LoadErrorState(
          title: l.loadErrorTitle,
          message: l.loadErrorBody,
          retryLabel: l.retry,
          onRetry: controller.busy ? null : () => controller.loadMemberships(),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        _earningsCard(l, controller.earnings),
        const SizedBox(height: 20),
        ScriptText(l.membershipsHeld,
            style: AppTypography.label.copyWith(
                fontSize: 10.5, letterSpacing: 1.1, color: AppColors.textMuted)),
        const SizedBox(height: 8),
        if (subscriptions.isEmpty)
          Container(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.hairline),
            ),
            child: ScriptText(l.membershipsEmpty,
                style: AppTypography.caption.copyWith(fontSize: 12)),
          )
        else
          for (final subscription in subscriptions) ...[
            _subscriptionRow(l, subscription),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 6),
        ScriptText(l.membershipsClubNote,
            style: AppTypography.caption
                .copyWith(fontSize: 11, height: 1.5, color: AppColors.textDim)),
      ],
    );
  }

  Widget _earningsCard(AppLocalizations l, CoachEarnings earnings) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScriptText(l.earningsThisMonth,
              style: AppTypography.label.copyWith(
                  fontSize: 10.5, letterSpacing: 1.1, color: AppColors.textMuted)),
          const SizedBox(height: 8),
          ScriptText(Formatters.egp(earnings.netCents, arabic: l.localeName.startsWith('ar')),
              style: AppTypography.screenTitle.copyWith(
                  fontSize: 30, height: 1, fontStyle: FontStyle.normal)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _figure(l, l.earningsGross, Formatters.egp(earnings.grossCents, arabic: l.localeName.startsWith('ar'))),
              ),
              Expanded(
                child: _figure(l, l.earningsCommission('${earnings.commissionPercent}%'),
                    Formatters.egp(earnings.commissionCents, arabic: l.localeName.startsWith('ar'))),
              ),
              Expanded(
                child: _figure(l, l.earningsPayments, '${earnings.payments}'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _figure(AppLocalizations l, String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScriptText(value,
              style: AppTypography.label.copyWith(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          ScriptText(label, style: AppTypography.caption.copyWith(fontSize: 10)),
        ],
      );

  Widget _subscriptionRow(AppLocalizations l, CoachSubscription subscription) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          UserAvatar(name: subscription.clientName, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(
                  subscription.clientName.isEmpty ? l.clientNoName : subscription.clientName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title.copyWith(fontSize: 14.5),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    if (subscription.planName != null)
                      Flexible(
                        child: ScriptText(subscription.planName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(fontSize: 11)),
                      ),
                    if (subscription.currentPeriodEnd != null) ...[
                      const SizedBox(width: 8),
                      ScriptText(l.membershipEnds(DateLabels.short(l, subscription.currentPeriodEnd!)),
                          style: AppTypography.caption
                              .copyWith(fontSize: 10.5, color: AppColors.textDim)),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: subscription.isActive ? AppColors.surfaceRaised : AppColors.redGlow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: ScriptText(
              subscription.isActive ? l.membershipActive : l.membershipPending,
              style: AppTypography.caption.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: subscription.isActive ? AppColors.greenBright : AppColors.red,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
