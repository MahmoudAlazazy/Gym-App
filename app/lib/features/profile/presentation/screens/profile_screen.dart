import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/i18n/locale_controller.dart';
import '../../../../core/i18n/locale_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';


/// Profile: the language, the memberships link and the way out.
///
/// Small on purpose. It exists because the tab bar had a Profile tab with
/// nowhere to go, and because sign out has to be reachable: signing out clears
/// the session, so the gate opens on the walkthrough next time instead of
/// walking back into home on a token that is no longer anyone's.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    this.userName,
    this.onOpenMemberships,
    this.onOpenFormCheck,
    this.onSignOut,
  });

  final String? userName;
  final VoidCallback? onOpenMemberships;
  final VoidCallback? onOpenFormCheck;
  final Future<void> Function()? onSignOut;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locales = LocaleScope.maybeOf(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 34, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.profileTitle,
                  style: AppTypography.screenTitle.copyWith(fontSize: 24, height: 0.95)),
              if (userName != null) ...[
                const SizedBox(height: 6),
                Text(userName!, style: AppTypography.subtitle.copyWith(fontSize: 13)),
              ],
              const SizedBox(height: 24),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.language,
                        style: AppTypography.label
                            .copyWith(fontSize: 10.5, letterSpacing: 1.2, color: AppColors.textMuted)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _languageChip(
                          context,
                          locales,
                          label: t.languageArabic,
                          locale: LocaleController.arabic,
                        ),
                        const SizedBox(width: 10),
                        _languageChip(
                          context,
                          locales,
                          label: t.languageEnglish,
                          locale: LocaleController.english,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(t.languageStoredOnDevice,
                        style: AppTypography.caption.copyWith(fontSize: 11.5)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _row(
                label: t.formCheckTitle,
                icon: Icons.videocam_outlined,
                onTap: onOpenFormCheck,
              ),
              const SizedBox(height: 12),
              _row(
                label: t.membershipsTitle,
                icon: Icons.card_membership_outlined,
                onTap: onOpenMemberships,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: onSignOut == null ? null : () => onSignOut!(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.hairlineStrong),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(t.signOut,
                      style: AppTypography.label.copyWith(fontSize: 13.5, color: AppColors.red)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairline),
        ),
        child: child,
      );

  Widget _languageChip(
    BuildContext context,
    LocaleController? locales, {
    required String label,
    required Locale locale,
  }) {
    final active = locales?.locale.languageCode == locale.languageCode;
    return Expanded(
      child: GestureDetector(
        onTap: locales == null ? null : () => locales.set(locale),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.red : AppColors.surfaceDeep,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: active ? AppColors.red : AppColors.hairline),
          ),
          child: ScriptText(label,
              style: AppTypography.label.copyWith(fontSize: 13, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _row({required String label, required IconData icon, VoidCallback? onTap}) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(child: ScriptText(label, style: AppTypography.label.copyWith(fontSize: 14))),
              const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
            ],
          ),
        ),
      );
}
