import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_typography.dart';
import 'package:gym_app/core/ui/widgets/forward_arrow.dart';
import 'package:gym_app/core/ui/widgets/script_text.dart';
import 'package:gym_app/core/ui/widgets/user_avatar.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../profile_cubit.dart';

/// His page, grouped: who he is, then the training screens, then the account
/// screens, then the one thing that ends the session.
///
/// Every row opens a screen the app really ships. The first row opens the
/// profile itself, unchanged, where the name, the phone and the photo are
/// edited; this page is the way in, not a replacement for it.
class ProfileMenuScreen extends StatelessWidget {
  const ProfileMenuScreen({
    super.key,
    this.controller,
    this.onOpenInfo,
    this.onOpenTargets,
    this.onOpenPushDay,
    this.onOpenMeals,
    this.onOpenExerciseBrowse,
    this.onOpenFormCheck,
    this.onOpenCredits,
    this.onOpenCoachChat,
    this.onOpenMembership,
    this.onOpenNotifications,
    this.onOpenSupport,
    this.onOpenTerms,
    this.onOpenPrivacy,
    this.onOpenLicenses,
    this.onClearData,
    this.onDeleteAccount,
    this.onAccountDeleted,
    this.onSignOut,
  });

  final ProfileCubit? controller;
  final VoidCallback? onOpenInfo;
  final VoidCallback? onOpenTargets;
  final VoidCallback? onOpenPushDay;
  final VoidCallback? onOpenMeals;
  final VoidCallback? onOpenExerciseBrowse;
  final VoidCallback? onOpenFormCheck;
  final VoidCallback? onOpenCredits;
  final VoidCallback? onOpenCoachChat;
  final VoidCallback? onOpenMembership;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenSupport;
  final VoidCallback? onOpenTerms;
  final VoidCallback? onOpenPrivacy;
  final VoidCallback? onOpenLicenses;

  /// Clears this device only: the session, the local choices and the cache.
  final Future<void> Function()? onClearData;

  /// Deletes the account on the server, with the password he typed. Null when
  /// there is no backend, which is also what hides the row. It answers with the
  /// server's failure code, or null when the account is gone.
  final Future<String?> Function(String password)? onDeleteAccount;

  /// Runs after the account is gone, so the caller can clear the device and put
  /// the walkthrough back. The dialog has already closed by then.
  final VoidCallback? onAccountDeleted;
  final Future<void> Function()? onSignOut;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    if (controller == null) return _body(context);
    return BlocBuilder<ProfileCubit, ProfileState>(
      bloc: controller,
      builder: (context, _) => _body(context),
    );
  }

  Widget _body(BuildContext context) {
    final t = AppLocalizations.of(context);
    final controller = this.controller;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.profileTitle,
                  style:
                      AppTypography.screenTitleFor(Directionality.of(context))
                          .copyWith(fontSize: 24)),
              const SizedBox(height: 18),
              _header(context, t, controller),
              const SizedBox(height: 22),
              _section(t.profileMyInfo, [
                _row(t.profileMyInfoRow, Icons.badge_outlined, onOpenInfo),
              ]),
              const SizedBox(height: 18),
              _section(t.profileTraining, [
                _row(t.profileTargets, Icons.flag_outlined, onOpenTargets),
                _row(t.profilePushDay, Icons.fitness_center_rounded,
                    onOpenPushDay),
                _row(t.profileMeals, Icons.restaurant_outlined, onOpenMeals),
                _row(t.profileExerciseBrowse, Icons.grid_view_rounded,
                    onOpenExerciseBrowse),
              ]),
              const SizedBox(height: 18),
              _section(t.profileAccount, [
                _row(t.profileFormCheck, Icons.videocam_outlined,
                    onOpenFormCheck),
                _row(t.profileCredits, Icons.photo_library_outlined,
                    onOpenCredits),
                _row(t.profileMessageCoach, Icons.chat_bubble_outline_rounded,
                    onOpenCoachChat),
                _row(t.profileMembership, Icons.card_membership_outlined,
                    onOpenMembership),
                _row(t.profileNotifications, Icons.notifications_none_rounded,
                    onOpenNotifications),
              ]),
              const SizedBox(height: 18),
              _section(t.profileSupport, [
                _row(t.profileSupportFaq, Icons.help_outline_rounded,
                    onOpenSupport),
                _row(t.profileTerms, Icons.description_outlined, onOpenTerms),
                _row(t.profilePrivacy, Icons.privacy_tip_outlined,
                    onOpenPrivacy),
                _row(t.profileLicenses, Icons.workspace_premium_outlined,
                    onOpenLicenses),
              ]),
              const SizedBox(height: 24),
              Text(t.profileDanger,
                  style: AppTypography.label.copyWith(
                      fontSize: 10.5,
                      letterSpacing: 1.2,
                      color: AppColors.red)),
              const SizedBox(height: 10),
              if (onClearData != null)
                _dangerCard(
                  label: t.profileClearData,
                  body: t.profileClearDataBody,
                  icon: Icons.delete_outline_rounded,
                  onTap: () => _confirmClear(context, t),
                ),
              if (onDeleteAccount != null)
                _dangerCard(
                  label: t.profileDeleteAccount,
                  body: t.profileDeleteAccountBody,
                  icon: Icons.person_off_outlined,
                  onTap: () => _confirmDelete(context, t),
                ),
              _dangerCard(
                label: t.signOut,
                body: t.profileSignOutBody,
                icon: Icons.logout_rounded,
                onTap: onSignOut == null ? null : () => onSignOut!(),
                spaced: false,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// One red row in the danger zone. All three read the same way, so the card is
  /// built once rather than copied with the labels swapped.
  Widget _dangerCard({
    required String label,
    required String body,
    required IconData icon,
    required VoidCallback? onTap,
    bool spaced = true,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        margin: spaced ? const EdgeInsets.only(bottom: 10) : null,
        decoration: BoxDecoration(
          color: const Color(0x14E6171F),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x55E6171F)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.red),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ScriptText(label,
                        style: AppTypography.label
                            .copyWith(fontSize: 14, color: AppColors.red)),
                    const SizedBox(height: 3),
                    Text(body,
                        style: AppTypography.caption.copyWith(fontSize: 11)),
                  ],
                ),
              ),
              const ForwardArrow(size: 18, color: AppColors.red),
            ],
          ),
        ),
      ),
    );
  }

  /// Deleting the account: the password is the confirmation the server asks for,
  /// and the dialog says what is lost before it asks for it.
  Future<void> _confirmDelete(BuildContext context, AppLocalizations t) async {
    final delete = onDeleteAccount;
    if (delete == null) return;
    final gone = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DeleteAccountDialog(
        title: t.deleteAccountTitle,
        body: t.deleteAccountBody,
        passwordLabel: t.deleteAccountPassword,
        passwordNeeded: t.deleteAccountPasswordNeeded,
        confirmLabel: t.deleteAccountConfirm,
        cancelLabel: t.cancel,
        problemFor: (code) => _deleteProblem(code, t),
        delete: delete,
      ),
    );
    if (gone == true) onAccountDeleted?.call();
  }

  /// What the server refused, in his language. A code nobody here knows says the
  /// honest thing rather than showing a raw error.
  String _deleteProblem(String code, AppLocalizations t) {
    switch (code) {
      case 'wrong_password':
        return t.deleteAccountWrongPassword;
      case 'coach_has_active_clients':
        return t.deleteAccountCoachClients;
      case 'already_deleted':
        return t.deleteAccountAlready;
      default:
        return t.deleteAccountFailed;
    }
  }

  /// The confirmation names exactly what goes and what stays, because a wipe
  /// that is vague is a wipe nobody can agree to.
  Future<void> _confirmClear(BuildContext context, AppLocalizations t) async {
    final clear = onClearData;
    if (clear == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(t.clearDataTitle,
            style: AppTypography.label.copyWith(fontSize: 16)),
        content: Text(t.clearDataBody,
            style: AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(t.cancel,
                style: AppTypography.label.copyWith(fontSize: 13)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(t.clearDataConfirm,
                style: AppTypography.label
                    .copyWith(fontSize: 13, color: AppColors.red)),
          ),
        ],
      ),
    );
    if (ok == true) await clear();
  }

  Widget _header(
      BuildContext context, AppLocalizations t, ProfileCubit? controller) {
    final name = controller?.name ?? '';
    final account = controller?.phone;
    final coach = controller?.coachName;
    return Row(
      children: [
        UserAvatar(
          name: name,
          photoUrl: controller?.avatarUrl,
          size: 76,
          showChangeBadge: false,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScriptText(name,
                  style:
                      AppTypography.screenTitleFor(Directionality.of(context))
                          .copyWith(fontSize: 22)),
              if (account != null && account.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(account,
                    style: AppTypography.subtitle.copyWith(fontSize: 12.5)),
              ],
              if (coach != null && coach.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(t.coachLine(coach),
                    style: AppTypography.caption.copyWith(fontSize: 12)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _section(String title, List<Widget> rows) {
    final shown = rows.whereType<Widget>().toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
          child: Text(title,
              style: AppTypography.label.copyWith(
                  fontSize: 10.5,
                  letterSpacing: 1.2,
                  color: AppColors.textDim)),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Column(
            children: [
              for (var i = 0; i < shown.length; i++) ...[
                if (i > 0)
                  const Divider(
                      height: 1, thickness: 1, color: AppColors.hairline),
                shown[i],
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// One door. A row with no screen behind it is not drawn at all.
  Widget _row(String label, IconData icon, VoidCallback? onTap) {
    if (onTap == null) return const SizedBox.shrink();
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: ScriptText(label,
                  style: AppTypography.label.copyWith(fontSize: 14)),
            ),
            const ForwardArrow(size: 18, color: AppColors.textDim),
          ],
        ),
      ),
    );
  }
}

/// The confirmation for deleting an account.
///
/// It owns the password field and the refusal line, so the controller is created
/// with the dialog and disposed with it, and a refused password leaves the
/// dialog open with the sentence that says nothing was deleted.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({
    required this.title,
    required this.body,
    required this.passwordLabel,
    required this.passwordNeeded,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.problemFor,
    required this.delete,
  });

  final String title;
  final String body;
  final String passwordLabel;
  final String passwordNeeded;
  final String confirmLabel;
  final String cancelLabel;
  final String Function(String code) problemFor;
  final Future<String?> Function(String password) delete;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final TextEditingController _password = TextEditingController();
  String? _problem;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_password.text.trim().isEmpty) {
      setState(() => _problem = widget.passwordNeeded);
      return;
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    final code = await widget.delete(_password.text);
    if (!mounted) return;
    if (code == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _problem = widget.problemFor(code);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title:
          Text(widget.title, style: AppTypography.label.copyWith(fontSize: 16)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.body,
              style:
                  AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5)),
          const SizedBox(height: 14),
          TextField(
            controller: _password,
            obscureText: true,
            enabled: !_busy,
            style: AppTypography.subtitle.copyWith(fontSize: 13),
            decoration: InputDecoration(
              labelText: widget.passwordLabel,
              labelStyle: AppTypography.caption.copyWith(fontSize: 12),
            ),
          ),
          if (_problem != null) ...[
            const SizedBox(height: 10),
            Text(_problem!,
                style: AppTypography.caption
                    .copyWith(fontSize: 11.5, color: AppColors.red)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(widget.cancelLabel,
              style: AppTypography.label.copyWith(fontSize: 13)),
        ),
        TextButton(
          onPressed: _busy ? null : _submit,
          child: Text(widget.confirmLabel,
              style: AppTypography.label
                  .copyWith(fontSize: 13, color: AppColors.red)),
        ),
      ],
    );
  }
}
