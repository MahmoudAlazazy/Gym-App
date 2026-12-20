import 'package:flutter/material.dart';

import '../../../../core/i18n/locale_controller.dart';
import '../../../../core/i18n/locale_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/demo_badge.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/row_chevron.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../auth/presentation/session_cubit.dart';
import '../../../form_checks/presentation/screens/form_checks_screen.dart';
import '../../../memberships/presentation/screens/memberships_screen.dart';
import '../../../memberships/presentation/screens/plans_screen.dart';
import '../profile_controller.dart';

/// The coach's own account, in the client app's profile language.
///
/// It is not a settings list with a photo on top. The header is the person: his
/// photo at the size a photo deserves, his name in the display face, and the one
/// line that says what he is here as. Under it, each block is a quiet heading
/// and a card of rows, with the label at the row's start edge and the value at
/// its end edge, so the page reads down two columns instead of a form. Signing
/// out is not one of those rows: it sits alone under a hairline, because it ends
/// the session rather than changing a setting.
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
    FocusScope.of(context).unfocus();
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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 30, 16, 84),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The display face is italic and tightly leaded, which Arabic
                // cannot take: it clips the ascenders. screenTitleFor picks the
                // upright Cairo face for an RTL reader.
                Text(l.profileTitle,
                    style: AppTypography.screenTitleFor(
                            Directionality.of(context))
                        .copyWith(fontSize: 24)),
                const SizedBox(height: 20),
                _header(context, l),
                const SizedBox(height: 24),
                _section(l.publicSection, [
                  _field(
                    label: l.headlineLabel,
                    controller: _headline,
                    hint: l.headlineLabel,
                    action: TextInputAction.next,
                  ),
                  _field(
                    label: l.bioLabel,
                    controller: _bio,
                    hint: l.bioLabel,
                    maxLines: 3,
                    action: TextInputAction.next,
                    paragraph: true,
                  ),
                  _field(
                    label: l.specialtyLabel,
                    controller: _specialty,
                    hint: l.specialtyLabel,
                    action: TextInputAction.next,
                  ),
                  _field(
                    label: l.cityLabel,
                    controller: _city,
                    hint: l.cityLabel,
                    action: TextInputAction.next,
                  ),
                  _field(
                    label: l.yearsLabel,
                    controller: _years,
                    keyboard: TextInputType.number,
                    action: TextInputAction.next,
                  ),
                  // The last field's line would otherwise sit on the card's own
                  // border.
                  const SizedBox(height: 6),
                ]),
                const SizedBox(height: 20),
                _section(l.accountSection, [
                  _field(
                    label: l.fullNameLabel,
                    controller: _name,
                    hint: l.fullNameLabel,
                    action: TextInputAction.next,
                  ),
                  _field(
                    label: l.phoneLabel,
                    controller: _phone,
                    hint: '+20 100 000 0000',
                    keyboard: TextInputType.phone,
                    action: TextInputAction.next,
                  ),
                  const SizedBox(height: 6),
                ]),
                const SizedBox(height: 20),
                _section(l.language, [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Row(
                      children: [
                        _languageChip(
                          context,
                          locale,
                          label: l.languageArabic,
                          locale: LocaleController.arabic,
                        ),
                        const SizedBox(width: 10),
                        _languageChip(
                          context,
                          locale,
                          label: l.languageEnglish,
                          locale: LocaleController.english,
                        ),
                      ],
                    ),
                  ),
                ]),
                const SizedBox(height: 20),
                _section(l.membershipsTitle, [
                  _entry(
                    icon: Icons.sell_outlined,
                    label: l.plansTitle,
                    body: l.plansEntryBody,
                    open: () => const PlansScreen(),
                  ),
                  _entry(
                    icon: Icons.credit_card_outlined,
                    label: l.membershipsHeld,
                    body: l.membershipsEntryBody,
                    open: () => const MembershipsScreen(),
                  ),
                ]),
                const SizedBox(height: 20),
                _section(l.profileMore, [
                  _entry(
                    icon: Icons.videocam_outlined,
                    label: l.formChecksTitle,
                    body: l.formChecksEntryBody,
                    open: () => const FormChecksScreen(),
                  ),
                ]),
                const SizedBox(height: 26),
                PrimaryButton(
                  label: l.commonSave,
                  onPressed: widget.controller.saving ? null : _save,
                ),
                const SizedBox(height: 30),
                Container(height: 1, color: AppColors.hairline),
                const SizedBox(height: 6),
                // Quiet, and on its own: leaving is not a setting next to the
                // others, it ends the session.
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () => _confirmSignOut(context, l),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 10),
                      minimumSize: const Size(0, 0),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: ScriptText(l.signOut,
                        style: AppTypography.label
                            .copyWith(fontSize: 13, color: AppColors.red)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The photo, the name, and the line that says which side of the app he is on.
  Widget _header(BuildContext context, AppLocalizations l) {
    final profile = widget.session.profile;
    final name = profile?.displayName ?? '';
    final rating = profile?.rating;
    final clients = profile?.clientsCount;
    // The display face is italic; Arabic takes the same face upright, the way
    // the screen title does.
    final nameStyle = AppTypography.heroTitle.copyWith(
      fontSize: 26,
      height: 1.05,
      fontStyle: Directionality.of(context) == TextDirection.rtl
          ? FontStyle.normal
          : FontStyle.italic,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        UserAvatar(name: name, photoUrl: profile?.avatarUrl, size: 96),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              ScriptText(
                name.isEmpty ? l.coachRole : name,
                textAlign: Directionality.of(context) == TextDirection.rtl
                    ? TextAlign.right
                    : TextAlign.left,
                style: nameStyle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              // The role and the demo badge share a narrow column; they scale
              // down together instead of overflowing it.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Row(
                  children: [
                    ScriptText(l.coachRole,
                        style: AppTypography.subtitle.copyWith(
                            fontSize: 12.5, color: AppColors.textSecondary)),
                    if (widget.demo) ...[
                      const SizedBox(width: 8),
                      const DemoBadge(),
                    ],
                  ],
                ),
              ),
              if (rating != null || clients != null) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (rating != null)
                      ScriptText('★ ${rating.toStringAsFixed(1)}',
                          style: AppTypography.label.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.gold)),
                    if (rating != null && clients != null)
                      ScriptText(' · ',
                          style: AppTypography.caption.copyWith(
                              fontSize: 11.5, color: AppColors.textMuted)),
                    if (clients != null)
                      ScriptText(l.clientsCountLabel(clients),
                          style: AppTypography.caption.copyWith(
                              fontSize: 11.5, color: AppColors.textMuted)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// A quiet heading and the card under it, the shape every block on this page
  /// takes.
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

  /// A label with the value as a field in the same place the value sits when it
  /// is read only: same face, same size, same end edge. Only a hairline under it
  /// says it can be typed in.
  Widget _field({
    required String label,
    required TextEditingController controller,
    String? hint,
    TextInputType? keyboard,
    int maxLines = 1,
    TextInputAction action = TextInputAction.done,
    bool paragraph = false,
  }) =>
      _RowField(
        label: label,
        controller: controller,
        hint: hint,
        keyboard: keyboard,
        maxLines: maxLines,
        action: action,
        paragraph: paragraph,
      );

  /// A row that opens one of the coach's own pages: a flat mark at the start, the
  /// label, the line that says what is behind it, and the chevron at the end.
  Widget _entry({
    required IconData icon,
    required String label,
    required String body,
    required Widget Function() open,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => open())),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(label,
                      style: AppTypography.label.copyWith(fontSize: 14)),
                  const SizedBox(height: 2),
                  ScriptText(body,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                          fontSize: 10.5, color: AppColors.textMuted)),
                ],
              ),
            ),
            const RowChevron(size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _languageChip(
    BuildContext context,
    LocaleController? locales, {
    required String label,
    required Locale locale,
  }) {
    // A screen rendered outside the app shell has no language controller, so the
    // switch shows the ambient language rather than nothing being chosen.
    final current = locales?.locale.languageCode ??
        Localizations.localeOf(context).languageCode;
    final active = current == locale.languageCode;
    return Expanded(
      child: GestureDetector(
        onTap: locales == null ? null : () => locales.set(locale),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.red : AppColors.surfaceDeep,
            borderRadius: BorderRadius.circular(10),
            border:
                Border.all(color: active ? AppColors.red : AppColors.hairline),
          ),
          child: ScriptText(label,
              style: AppTypography.label
                  .copyWith(fontSize: 13, fontWeight: FontWeight.w700)),
        ),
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

/// One row of a card: the label at the row's start edge, the field at its end
/// edge, and a hairline under it that turns red while he is in it, so the line
/// says where the typing goes.
class _RowField extends StatefulWidget {
  const _RowField({
    required this.label,
    required this.controller,
    this.hint,
    this.keyboard,
    this.maxLines = 1,
    this.action = TextInputAction.done,
    this.paragraph = false,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboard;
  final int maxLines;
  final TextInputAction action;

  /// A paragraph keeps the start edge while it is typed: Arabic ragged on the
  /// wrong side is not a paragraph.
  final bool paragraph;

  @override
  State<_RowField> createState() => _RowFieldState();
}

class _RowFieldState extends State<_RowField> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChanged);
    _focus.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final multiLine = widget.maxLines > 1;
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: _focus.hasFocus ? AppColors.red : AppColors.hairline,
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
      child: Row(
        crossAxisAlignment:
            multiLine ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: multiLine ? 14 : 0),
            child: Text(widget.label,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.textDim)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              textAlign: widget.paragraph
                  ? (rtl ? TextAlign.right : TextAlign.left)
                  : (rtl ? TextAlign.left : TextAlign.right),
              keyboardType: widget.keyboard,
              textInputAction: widget.action,
              maxLines: widget.maxLines,
              style: AppTypography.label
                  .copyWith(fontSize: 13, color: Colors.white),
              cursorColor: AppColors.red,
              cursorWidth: 1.5,
              // The theme's field is a filled box with an outline, which is a
              // form. This row is a value that happens to be editable, so the
              // box is turned off here and the row's own hairline does the work.
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                hintText: widget.hint,
                hintStyle: AppTypography.label
                    .copyWith(fontSize: 13, color: AppColors.textMuted),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
