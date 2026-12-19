import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gym_app/core/ui/widgets/forward_arrow.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/constants/coach_defaults.dart';
import '../../../../core/i18n/locale_controller.dart';
import '../../../../core/i18n/locale_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/formatters.dart';
import '../profile_cubit.dart';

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
    this.onOpenFormCheck,
    this.onSignOut,
  });

  /// The signed-in person and everything the page shows about him. Null in a
  /// golden, where there is no session to read.
  final ProfileCubit? controller;

  /// Used only when there is no controller.
  final String? userName;
  final VoidCallback? onOpenFormCheck;
  final Future<void> Function()? onSignOut;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  /// What he has typed. The saved values live in the controller; these two hold
  /// the edit, so a rebuild from a save never throws away a draft.
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();

  /// Which field he is in, so the line under it turns red and he can see where
  /// the typing goes.
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();

  /// The account arrives after the first frame, so the fields are filled once
  /// when it lands and never again: after that the text in them is his.
  bool _seeded = false;

  /// The page redraws on every state the cubit emits, and the fields are filled
  /// once, when the account first lands.
  StreamSubscription<ProfileState>? _subscription;

  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    if (controller == null) return;
    _seed(controller);
    _subscription = controller.stream.listen((_) => _onControllerChanged());
    _nameFocus.addListener(_onFocusChanged);
    _phoneFocus.addListener(_onFocusChanged);
    if (!controller.isDemo) controller.load();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _onFocusChanged() => setState(() {});

  void _seed(ProfileCubit controller) {
    if (_seeded || controller.user == null) return;
    _seeded = true;
    _name.text = controller.name ?? '';
    _phone.text = controller.phone ?? '';
  }

  void _onControllerChanged() {
    final controller = widget.controller;
    if (controller == null) return;
    _seed(controller);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null) return _body(context);
    return BlocBuilder<ProfileCubit, ProfileState>(
      bloc: controller,
      builder: (context, _) => _body(context),
    );
  }

  Widget _body(BuildContext context) {
    final t = AppLocalizations.of(context);
    final controller = widget.controller;
    final name = controller?.name ?? widget.userName;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 30, 16, 84),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The display face is italic and tightly leaded, which Arabic
              // cannot take: it clips the ascenders. screenTitleFor picks the
              // upright Cairo face for an RTL reader.
              Text(t.profileTitle,
                  style:
                      AppTypography.screenTitleFor(Directionality.of(context))
                          .copyWith(fontSize: 24)),
              const SizedBox(height: 20),
              _header(context, t, controller, name),
              if (controller?.photoFailed ?? false) ...[
                const SizedBox(height: 10),
                Text(t.photoFailed,
                    style: AppTypography.caption
                        .copyWith(fontSize: 11.5, color: AppColors.red)),
              ],
              const SizedBox(height: 24),
              _section(t.accountDetails, _accountRows(t, controller, name)),
              if (_problem(t) != null) ...[
                const SizedBox(height: 8),
                _note(_problem(t)!, AppColors.red),
              ],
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
                          '${Formatters.egp(controller.active!.priceMinor, arabic: t.localeName.startsWith('ar'))}',
                ),
              ]),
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
                          style:
                              AppTypography.caption.copyWith(fontSize: 11.5)),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              _section(t.profileMore, [
                _link(t.formCheckTitle, Icons.videocam_outlined,
                    widget.onOpenFormCheck),
              ]),
              if (controller != null && controller.canSave) ...[
                const SizedBox(height: 26),
                PrimaryButton(
                  label: controller.busy ? t.profileSaving : t.profileUpdate,
                  onPressed: _canSubmit(t) ? _save : null,
                  icon: controller.busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : null,
                ),
                if (_status(t) != null) ...[
                  const SizedBox(height: 10),
                  _status(t)!,
                ],
              ],
              const SizedBox(height: 30),
              Container(height: 1, color: AppColors.hairline),
              const SizedBox(height: 6),
              // Quiet, and on its own: leaving is not a setting next to the
              // others, it ends the session.
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: widget.onSignOut == null
                      ? null
                      : () => widget.onSignOut!(),
                  style: TextButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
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
    ProfileCubit? controller,
    String? name,
  ) {
    final canChange = controller != null && !controller.isDemo;
    final role = t.profileRoleClient;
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
                style:
                    AppTypography.heroTitle.copyWith(fontSize: 26, height: 1.0),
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
      Directionality.of(context) == TextDirection.rtl
          ? TextAlign.right
          : TextAlign.left;

  /// The same for the row's end edge.
  TextAlign _endAlign(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl
          ? TextAlign.left
          : TextAlign.right;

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
            UserAvatar(
              name: coachName,
              // A coach with no photo of his own shows the default artwork; with
              // no coach at all the row keeps the initial-only circle.
              image: coachName == null ? null : CoachDefaults.defaultPhoto,
              size: 34,
            ),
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

  Widget _link(String label, IconData icon, VoidCallback? onTap) =>
      GestureDetector(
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
              const DrillChevron(size: 18, color: AppColors.textSecondary),
            ],
          ),
        ),
      );

  /// The two rows of ACCOUNT DETAILS: fields he can change when there is a
  /// server to save them to, and plain values when there is not.
  List<Widget> _accountRows(
      AppLocalizations t, ProfileCubit? controller, String? name) {
    if (controller == null || !controller.canSave) {
      return [
        _detail(t.profileName, name),
        _detail(t.profilePhone, controller?.phone),
      ];
    }
    return [
      _field(
        label: t.profileName,
        controller: _name,
        focus: _nameFocus,
        hint: t.profileNoName,
        maxLength: 120,
        textInputAction: TextInputAction.next,
      ),
      _field(
        label: t.profilePhone,
        controller: _phone,
        focus: _phoneFocus,
        hint: '—',
        keyboard: TextInputType.phone,
        maxLength: 32,
      ),
      // The last field's line would otherwise sit on the card's own border.
      const SizedBox(height: 6),
    ];
  }

  /// A label with the value as a field in the same place the value sits when it
  /// is read-only: same face, same size, same end edge. Only a hairline under it
  /// says it can be typed in.
  Widget _field({
    required String label,
    required TextEditingController controller,
    required FocusNode focus,
    required String hint,
    int? maxLength,
    TextInputType? keyboard,
    TextInputAction textInputAction = TextInputAction.done,
  }) =>
      Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: focus.hasFocus ? AppColors.red : AppColors.hairline,
            ),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
        child: Row(
          children: [
            Text(label,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.textDim)),
            const SizedBox(width: 14),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focus,
                textAlign: _endAlign(context),
                keyboardType: keyboard,
                textInputAction: textInputAction,
                style: AppTypography.label
                    .copyWith(fontSize: 13, color: Colors.white),
                cursorColor: AppColors.red,
                cursorWidth: 1.5,
                maxLength: maxLength,
                // The counter is not part of this design and the limit is a
                // guard, not something he has to watch.
                buildCounter: (_,
                        {required currentLength,
                        required isFocused,
                        maxLength}) =>
                    null,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  hintText: hint,
                  hintStyle: AppTypography.label
                      .copyWith(fontSize: 13, color: AppColors.textMuted),
                  border: InputBorder.none,
                ),
                onChanged: (_) {
                  widget.controller?.clearSaved();
                  setState(() {});
                },
                onSubmitted: (_) {
                  if (_canSubmit(AppLocalizations.of(context))) _save();
                },
              ),
            ),
          ],
        ),
      );

  /// The first thing wrong with the draft, or null. Both rules are the API's
  /// own, so the button never offers a save the server would refuse.
  String? _problem(AppLocalizations t) {
    final controller = widget.controller;
    if (controller == null || !controller.canSave) return null;
    if (!ProfileCubit.nameIsUsable(_name.text))
      return t.profileNameRequired;
    if (!ProfileCubit.phoneIsUsable(_phone.text))
      return t.profilePhoneInvalid;
    return null;
  }

  bool _hasEdits(ProfileCubit controller) {
    final name = (controller.name ?? '').trim();
    final phone = (controller.phone ?? '').trim();
    return _name.text.trim() != name || _phone.text.trim() != phone;
  }

  /// The Update button is live only when there is something to save: an edit
  /// that passes both rules, with nothing already in flight.
  bool _canSubmit(AppLocalizations t) {
    final controller = widget.controller;
    if (controller == null || controller.busy) return false;
    if (_problem(t) != null) return false;
    return _hasEdits(controller);
  }

  Future<void> _save() async {
    final controller = widget.controller;
    if (controller == null) return;
    FocusScope.of(context).unfocus();
    await controller.save(fullName: _name.text, phone: _phone.text);
    if (!mounted) return;
    // What the server kept is what the fields show, even when it differs from
    // what was typed.
    if (controller.saved) {
      _name.text = controller.name ?? '';
      _phone.text = controller.phone ?? '';
    }
  }

  /// One line under the button: what happened, or nothing.
  Widget? _status(AppLocalizations t) {
    final controller = widget.controller;
    if (controller == null || controller.busy) return null;
    if (controller.saved) return _note(t.profileSaved, AppColors.greenBright);
    return switch (controller.saveProblem) {
      'network' => _note(t.profileSaveNetwork, AppColors.red),
      'invalid' => _note(t.profileSaveInvalid, AppColors.red),
      'failed' ||
      'session' ||
      'busy' =>
        _note(t.profileSaveFailed, AppColors.red),
      _ => null,
    };
  }

  Widget _note(String text, Color color) => ScriptText(
        text,
        style: AppTypography.caption.copyWith(fontSize: 12, color: color),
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
}
