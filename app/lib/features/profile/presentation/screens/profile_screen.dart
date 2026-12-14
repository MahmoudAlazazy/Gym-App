import 'package:flutter/material.dart';
import 'package:gym_app/core/ui/widgets/forward_arrow.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/i18n/locale_controller.dart';
import '../../../../core/i18n/locale_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/formatters.dart';
import '../profile_controller.dart';

/// The person's own page.
///
/// It is not a settings list with a name on top. The header is the person: his
/// photo at the size a photo deserves, his name in the display face, and the one
/// line that says what he is here as. Under it come the facts that belong to his
/// side of the app, because a coach and a client are two different pages in the
/// same language: a coach sees what he teaches and what his plan costs, a client
/// sees who trains him and what he holds. Signing out is not one of those rows.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.controller,
    this.userName,
    this.onOpenMemberships,
    this.onOpenFormCheck,
    this.onSignOut,
  });

  /// The signed-in person and everything the page shows about him. Null in a
  /// golden, where there is no session to read.
  final ProfileController? controller;

  /// Used only when there is no controller.
  final String? userName;
  final VoidCallback? onOpenMemberships;
  final VoidCallback? onOpenFormCheck;
  final Future<void> Function()? onSignOut;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    if (controller != null && !controller.isDemo) controller.load();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null) return _body(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _body(context),
    );
  }

  Widget _body(BuildContext context) {
    final t = AppLocalizations.of(context);
    final controller = widget.controller;
    final name = controller?.name ?? widget.userName;
    final isCoach = controller?.isCoach ?? false;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 30, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The display face is italic and tightly leaded, which Arabic
              // cannot take: it clips the ascenders. screenTitleFor picks the
              // upright Cairo face for an RTL reader.
              Text(t.profileTitle,
                  style: AppTypography.screenTitleFor(Directionality.of(context))
                      .copyWith(fontSize: 24)),
              const SizedBox(height: 20),
              _header(context, t, controller, name, isCoach),
              if (controller?.photoFailed ?? false) ...[
                const SizedBox(height: 10),
                Text(t.photoFailed,
                    style: AppTypography.caption
                        .copyWith(fontSize: 11.5, color: AppColors.red)),
              ],
              const SizedBox(height: 24),
              _section(t.accountDetails, [
                _detail(t.profileName, name),
                _detail(t.profilePhone, controller?.phone),
              ]),
              if (isCoach) ...[
                const SizedBox(height: 20),
                _section(t.coachingDetails, [
                  _detail(
                    t.profileYears,
                    controller?.yearsExperience == null
                        ? null
                        : t.profileYearsValue(controller!.yearsExperience!),
                  ),
                  _detail(
                    t.profileSpecialities,
                    (controller?.specialities ?? const []).isEmpty
                        ? null
                        : controller!.specialities.join(' · '),
                  ),
                  _detail(
                    t.profilePlanPrice,
                    controller?.planPriceMinor == null
                        ? null
                        : Formatters.egp(controller!.planPriceMinor!),
                  ),
                  _detail(t.profileVerification,
                      (controller?.hasIdOnFile ?? false) ? t.profileOnFile : null),
                ]),
              ] else ...[
                const SizedBox(height: 20),
                _section(t.profileYourCoach, [
                  _coachRow(t, controller?.coachName),
                ]),
                const SizedBox(height: 20),
                _section(t.profileYourPlan, [
                  // The label is how the plan renews; the value is what he
                  // holds and what it costs.
                  _detail(
                    controller?.active == null
                        ? t.profileYourPlan
                        : (controller!.active!.intervalMonths == 1
                            ? t.periodMonthly
                            : t.periodMonths(controller.active!.intervalMonths)),
                    controller?.active == null
                        ? t.profileNoPlan
                        : '${controller!.active!.planName} · '
                            '${Formatters.egp(controller.active!.priceMinor)}',
                  ),
                ]),
              ],
              const SizedBox(height: 20),
              _section(t.profilePreferences, [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _languageChip(
                            context,
                            LocaleScope.maybeOf(context),
                            label: t.languageArabic,
                            locale: LocaleController.arabic,
                          ),
                          const SizedBox(width: 10),
                          _languageChip(
                            context,
                            LocaleScope.maybeOf(context),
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
              ]),
              const SizedBox(height: 20),
              _section(t.profileMore, [
                _link(t.formCheckTitle, Icons.videocam_outlined, widget.onOpenFormCheck),
                _divider(),
                _link(t.membershipsTitle, Icons.card_membership_outlined,
                    widget.onOpenMemberships),
              ]),
              const SizedBox(height: 30),
              Container(height: 1, color: AppColors.hairline),
              const SizedBox(height: 6),
              // Quiet, and on its own: leaving is not a setting next to the
              // others, it ends the session.
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed:
                      widget.onSignOut == null ? null : () => widget.onSignOut!(),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                    minimumSize: const Size(0, 0),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: ScriptText(t.signOut,
                      style: AppTypography.label
                          .copyWith(fontSize: 13, color: AppColors.red)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The photo, the name, and the line that says which side of the app he is on.
  Widget _header(
    BuildContext context,
    AppLocalizations t,
    ProfileController? controller,
    String? name,
    bool isCoach,
  ) {
    final canChange = controller != null && !controller.isDemo;
    final specialities = controller?.specialities ?? const <String>[];
    final role = isCoach ? t.profileRoleCoach : t.profileRoleClient;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        UserAvatar(
          name: name,
          photoUrl: controller?.avatarUrl,
          size: 96,
          showChangeBadge: canChange,
          onTap: canChange ? controller.changePhoto : null,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              // Pinned to the column's start edge by the layout, for the same
              // reason as the values: a Latin name inside an Arabic page would
              // otherwise sit against the opposite edge from the line under it.
              ScriptText(
                name ?? t.profileNoName,
                textAlign: _startAlign(context),
                style: AppTypography.heroTitle.copyWith(fontSize: 26, height: 1.0),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              // The role word is the app's, in his language. A coach's
              // specialities are his own words and are often long, so they take
              // their own line under it: a separator here ends up alone at the
              // end of a wrapped line, which reads like a mistake.
              ScriptText(
                role,
                style: AppTypography.subtitle
                    .copyWith(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              if (isCoach && specialities.isNotEmpty) ...[
                const SizedBox(height: 2),
                ScriptText(
                  specialities.join(', '),
                  style: AppTypography.caption
                      .copyWith(fontSize: 11.5, color: AppColors.textDim),
                  maxLines: 2,
                ),
              ],
              const SizedBox(height: 8),
              if (canChange)
                GestureDetector(
                  onTap: controller.busy ? null : controller.changePhoto,
                  behavior: HitTestBehavior.opaque,
                  child: Text(
                    controller.busy
                        ? t.savingPhoto
                        : (controller.avatarUrl == null
                            ? t.addPhoto
                            : t.changePhoto),
                    style: AppTypography.label.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.red),
                  ),
                )
              else
                Text(t.photoNeedsConnection,
                    style: AppTypography.caption.copyWith(fontSize: 11.5)),
            ],
          ),
        ),
      ],
    );
  }

  /// Text alignment for the row's start edge. Resolved here rather than with
  /// TextAlign.start, because the widget lays a Latin string out in its own
  /// direction and would then align it to its own start, not the page's.
  TextAlign _startAlign(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? TextAlign.right : TextAlign.left;

  /// The same for the row's end edge.
  TextAlign _endAlign(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? TextAlign.left : TextAlign.right;

  Widget _section(String heading, List<Widget> rows) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 2),
            child: Text(heading,
                style: AppTypography.label.copyWith(
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                    color: AppColors.textMuted)),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.hairline),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(children: rows),
          ),
        ],
      );

  /// A label and its value. A value the profile does not have yet says so in
  /// the muted colour instead of leaving a gap that reads as a bug.
  Widget _detail(String label, String? value) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        child: Row(
          children: [
            Text(label,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.textDim)),
            const SizedBox(width: 14),
            // The value is pinned to the row's end edge by the layout, not by
            // the paragraph direction: a Latin value inside an Arabic row would
            // otherwise start from its own left and the two rows of a card would
            // not share an edge. The string still lays out in its own direction
            // inside that box, so a number and its currency stay LTR.
            Expanded(
              child: ScriptText(
                value ?? '—',
                textAlign: _endAlign(context),
                maxLines: 2,
                style: AppTypography.label.copyWith(
                  fontSize: 13,
                  color: value == null ? AppColors.textMuted : Colors.white,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _coachRow(AppLocalizations t, String? coachName) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
        child: Row(
          children: [
            UserAvatar(name: coachName, size: 34),
            const SizedBox(width: 12),
            Expanded(
              child: ScriptText(
                coachName ?? t.profileNoCoach,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  fontSize: 13.5,
                  color: coachName == null ? AppColors.textMuted : Colors.white,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _link(String label, IconData icon, VoidCallback? onTap) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                  child: ScriptText(label,
                      style: AppTypography.label.copyWith(fontSize: 14))),
              const DrillChevron(
                  size: 18, color: AppColors.textSecondary),
            ],
          ),
        ),
      );

  Widget _divider() => Container(height: 1, color: AppColors.hairline);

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
}
