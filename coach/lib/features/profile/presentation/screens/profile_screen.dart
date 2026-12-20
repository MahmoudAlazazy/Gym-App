import 'package:flutter/material.dart';

import '../../../../core/i18n/locale_controller.dart';
import '../../../../core/i18n/locale_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/app_chip.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/demo_badge.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/row_chevron.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../auth/presentation/session_cubit.dart';
import '../../../form_checks/presentation/screens/form_checks_screen.dart';
import '../../../memberships/presentation/screens/memberships_screen.dart';
import '../../../memberships/presentation/screens/plans_screen.dart';
import '../profile_controller.dart';

/// The coach's own account: how he appears to his clients, and the two things
/// he changes most — his numbers and the language.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.controller,
    required this.session,
    this.demo = false,
  });

  final ProfileController controller;
  final SessionCubit session;
  final bool demo;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _headline = TextEditingController();
  final _bio = TextEditingController();
  final _specialty = TextEditingController();
  final _city = TextEditingController();
  final _years = TextEditingController();
  bool _filled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_filled) return;
    _filled = true;
    final profile = widget.session.profile;
    _name.text = profile?.fullName ?? '';
    _phone.text = profile?.phone ?? '';
    _headline.text = profile?.headline ?? '';
    _bio.text = profile?.bio ?? '';
    _specialty.text = profile?.specialty ?? '';
    _city.text = profile?.city ?? '';
    _years.text = profile?.yearsExperience?.toString() ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _headline.dispose();
    _bio.dispose();
    _specialty.dispose();
    _city.dispose();
    _years.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final ok = await widget.controller.save(
      fullName: _name.text,
      phone: _phone.text,
      headline: _headline.text,
      bio: _bio.text,
      specialty: _specialty.text,
      city: _city.text,
      years: _years.text,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
          SnackBar(content: ScriptText(ok ? l.profileSaved : l.saveFailed)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // The language switch needs the controller that owns the stored choice. A
    // screen rendered outside the app shell (a design test) has no controller,
    // so it shows the ambient language and the switch stays inert.
    final locale = LocaleScope.maybeOf(context);
    final languageCode = locale?.locale.languageCode ??
        Localizations.localeOf(context).languageCode;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) => ListView(
            padding: EdgeInsets.zero,
            children: [
              _cover(context, l),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionCard(
                      title: l.publicSection,
                      child: Column(
                        children: [
                          CoachField(
                              label: l.headlineLabel,
                              controller: _headline,
                              hint: l.headlineLabel),
                          const SizedBox(height: 12),
                          CoachField(
                            label: l.bioLabel,
                            controller: _bio,
                            hint: l.bioLabel,
                            maxLines: 3,
                          ),
                          const SizedBox(height: 12),
                          // The specialty is the long one ("قوة وتضخيم"),
                          // so it takes the widest share; an equal third
                          // clipped a word off it.
                          Row(
                            children: [
                              Expanded(
                                flex: 5,
                                child: CoachField(
                                    label: l.specialtyLabel,
                                    controller: _specialty),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                  flex: 4,
                                  child: CoachField(
                                      label: l.cityLabel, controller: _city)),
                              const SizedBox(width: 8),
                              SizedBox(
                                // Wide enough for "Years of experience" on one
                                // line: at 60 it broke inside the word.
                                width: 92,
                                child: CoachField(
                                  label: l.yearsLabel,
                                  controller: _years,
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SectionCard(
                      title: l.accountSection,
                      child: Column(
                        children: [
                          CoachField(
                              key: const ValueKey<String>('profile-name'),
                              label: l.fullNameLabel,
                              controller: _name,
                              hint: l.fullNameLabel),
                          const SizedBox(height: 12),
                          CoachField(
                            label: l.phoneLabel,
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            hint: '+20 100 000 0000',
                          ),
                          const SizedBox(height: 14),
                          PrimaryButton(
                            label: l.commonSave,
                            onPressed: widget.controller.saving ? null : _save,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SectionCard(
                      title: l.language,
                      child: Row(
                        children: [
                          AppChip(
                            label: l.languageArabic,
                            selected: languageCode == 'ar',
                            onTap: locale == null
                                ? null
                                : () => locale.set(LocaleController.arabic),
                          ),
                          const SizedBox(width: 8),
                          AppChip(
                            label: l.languageEnglish,
                            selected: languageCode == 'en',
                            onTap: locale == null
                                ? null
                                : () => locale.set(LocaleController.english),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SectionCard(
                      title: l.membershipsTitle,
                      child: Column(
                        children: [
                          _entry(
                            context,
                            icon: Icons.sell_outlined,
                            label: l.plansTitle,
                            body: l.plansEntryBody,
                            open: () => const PlansScreen(),
                          ),
                          const SizedBox(height: 10),
                          _entry(
                            context,
                            icon: Icons.credit_card_outlined,
                            label: l.membershipsHeld,
                            body: l.membershipsEntryBody,
                            open: () => const MembershipsScreen(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    SectionCard(
                      title: l.profileMore,
                      child: _entry(
                        context,
                        icon: Icons.videocam_outlined,
                        label: l.formChecksTitle,
                        body: l.formChecksEntryBody,
                        open: () => const FormChecksScreen(),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _confirmSignOut(context, l),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0x55E6171F)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13)),
                        ),
                        icon: const Icon(Icons.logout_rounded,
                            size: 17, color: AppColors.red),
                        label: ScriptText(l.signOut,
                            style: AppTypography.label.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.red)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A row that opens one of the coach's own pages. Same shape as the rows in
  /// the client app, so the two apps read the same way.
  Widget _entry(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String body,
    required Widget Function() open,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => open())),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0x1AE6171F),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: AppColors.red),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(label, style: AppTypography.label.copyWith(fontSize: 13.5)),
                const SizedBox(height: 2),
                ScriptText(body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(fontSize: 10.5)),
              ],
            ),
          ),
          const RowChevron(),
        ],
      ),
    );
  }

  Widget _cover(BuildContext context, AppLocalizations l) {
    final profile = widget.session.profile;
    final name = profile?.displayName ?? '';
    return SizedBox(
      height: 208,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Image.asset('assets/images/gym_bg.jpg', fit: BoxFit.cover),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x99050505), Color(0xFF050505)],
                  stops: [0.1, 1],
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                UserAvatar(name: name, photoUrl: profile?.avatarUrl, size: 64),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The role chip and the demo badge share a narrow column;
                      // they scale down together instead of overflowing it.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: AppColors.red,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: ScriptText(l.coachRole,
                                  style: AppTypography.caption.copyWith(
                                      fontSize: 11,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700)),
                            ),
                            if (widget.demo) ...[
                              const SizedBox(width: 8),
                              const DemoBadge()
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      ScriptText(name.isEmpty ? l.coachRole : name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.screenTitleFor(
                                  Directionality.of(context))
                              .copyWith(fontSize: 25)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            top: 14,
            // Two badges: the rating and the client count. Years of experience
            // is edited in the form below, so it is not repeated up here.
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (profile?.rating != null)
                  _badge('★ ${profile!.rating!.toStringAsFixed(1)}',
                      l.ratingLabel),
                if (profile?.clientsCount != null)
                  _badge('${profile!.clientsCount}', l.statClients),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xCC050505),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.hairlineStrong),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScriptText(value,
              style: AppTypography.label.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.gold)),
          const SizedBox(width: 5),
          ScriptText(label,
              style: AppTypography.caption.copyWith(fontSize: 9.5)),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, AppLocalizations l) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.sheet,
        title: ScriptText(l.signOutConfirm,
            style: AppTypography.title.copyWith(fontSize: 16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: ScriptText(l.commonCancel,
                style: AppTypography.label
                    .copyWith(fontSize: 13, color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: ScriptText(l.signOut,
                style: AppTypography.label
                    .copyWith(fontSize: 13, color: AppColors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.session.signOut();
    }
  }
}
