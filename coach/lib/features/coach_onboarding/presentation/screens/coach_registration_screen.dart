import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/error/coach_error_text.dart';
import '../../../../core/services/document_picker.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/auth_surface.dart';
import '../../../../core/ui/widgets/receipt_picker.dart';
import '../../domain/entities/coach_application.dart';
import '../widgets/coach_decor.dart';
import '../widgets/coach_fields.dart';
import '../widgets/frosted_date_picker.dart';
import '../widgets/frosted_overlay.dart';

/// Coach registration, three steps, laid out like his reference: centred title,
/// numbered step header with a connecting line, icon fields, red pill.
///
/// The last button submits the application for review. It does not make anyone a
/// coach: the account stays a client until someone approves it, and the database
/// is what enforces that.
class CoachRegistrationScreen extends StatefulWidget {
  const CoachRegistrationScreen({
    super.key,
    this.initial,
    this.onSubmit,
    this.onPickDocument,
    this.initialStep = 0,
    this.initialEmail,
  });

  final CoachApplication? initial;
  final void Function(CoachApplication application)? onSubmit;
  /// Picks a document and stores it, returning the path and the name to show.
  /// Null means nothing was chosen (the applicant cancelled).
  final Future<StoredDocument?> Function()? onPickDocument;

  /// Which step the form opens on. Design review and goldens use it; the app
  /// always starts at 0.
  final int initialStep;

  /// The address the account was just made with, so step one does not ask for
  /// it a second time.
  final String? initialEmail;

  @override
  State<CoachRegistrationScreen> createState() => _CoachRegistrationScreenState();
}

class _CoachRegistrationScreenState extends State<CoachRegistrationScreen> {
  /// Stored value, and the word shown for it in the current language. The
  /// stored value stays the English one so the admin console and the coach
  /// directory read the same thing whatever language the coach registered in.
  List<(String, String)> _specialityOptions(AppLocalizations t) => [
        ('Strength', t.specialityStrength),
        ('Fat loss', t.specialityFatLoss),
        ('Mobility', t.specialityMobility),
        ('HIIT', t.specialityHiit),
        ('Bodybuilding', t.specialityBodybuilding),
        ('Powerlifting', t.specialityPowerlifting),
        ('Home training', t.specialityHomeTraining),
        ('Postpartum', t.specialityPostpartum),
      ];

  /// The countries the app offers today, Egypt first because that is the
  /// market. Same shape as the specialities: stored English, shown localized.
  List<(String, String)> _countries(AppLocalizations t) => [
        ('Egypt', t.countryEgypt),
        ('Saudi Arabia', t.countrySaudiArabia),
        ('United Arab Emirates', t.countryUnitedArabEmirates),
        ('Kuwait', t.countryKuwait),
        ('Qatar', t.countryQatar),
        ('Jordan', t.countryJordan),
        ('Bahrain', t.countryBahrain),
        ('Oman', t.countryOman),
        ('Morocco', t.countryMorocco),
        ('Tunisia', t.countryTunisia),
        ('Algeria', t.countryAlgeria),
        ('Other', t.countryOther),
      ];

  late var _step = widget.initialStep;
  late final _name = TextEditingController(text: widget.initial?.fullName ?? '');
  late final _email = TextEditingController(
      text: widget.initial?.email ?? widget.initialEmail ?? '');
  late final _phone = TextEditingController(text: widget.initial?.phone ?? '');
  late final _years = TextEditingController(
      text: widget.initial?.yearsExperience?.toString() ?? '');
  late final _certs = TextEditingController(text: widget.initial?.certifications ?? '');
  late final _bio = TextEditingController(text: widget.initial?.bio ?? '');
  late final Set<String> _specialities = {...?widget.initial?.specialities};
  late String? _document = widget.initial?.verificationPath;
  String? _documentName;
  StoredDocument? _picked;
  String? _documentError;
  bool _picking = false;
  late DateTime? _dob = widget.initial?.dateOfBirth;
  late String? _country = widget.initial?.country;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _years, _certs, _bio]) {
      c.dispose();
    }
    super.dispose();
  }

  CoachApplication get _application => CoachApplication(
        fullName: _name.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        dateOfBirth: _dob,
        country: _country,
        specialities: _specialities.toList(),
        yearsExperience: int.tryParse(_years.text.trim()),
        certifications: _certs.text.trim(),
        bio: _bio.text.trim(),
        verificationPath: _document,
      );

  bool get _canAdvance {
    switch (_step) {
      case 0:
        return _name.text.trim().isNotEmpty &&
            _email.text.trim().isNotEmpty &&
            _phone.text.trim().isNotEmpty &&
            _dob != null &&
            (_country?.isNotEmpty ?? false);
      case 1:
        return _specialities.isNotEmpty && (int.tryParse(_years.text.trim()) ?? -1) >= 0;
      default:
        return _document?.isNotEmpty ?? false;
    }
  }

  Future<void> _pickDocument() async {
    final pick = widget.onPickDocument;
    if (pick == null || _picking) return;
    final t = AppLocalizations.of(context);
    setState(() {
      _picking = true;
      _documentError = null;
    });
    try {
      final stored = await pick();
      if (!mounted) return;
      setState(() {
        _picking = false;
        if (stored != null) {
          _document = stored.path;
          _documentName = stored.name;
          _picked = stored;
        }
      });
    } catch (e) {
      if (!mounted) return;
      // A file the phone would not open is the file's answer, not the account's:
      // the sentence says which one it was.
      if (kDebugMode) debugPrint('coach document pick failed: $e');
      setState(() {
        _picking = false;
        _documentError = coachErrorText(t, e);
      });
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showFrostedDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 25, 1, 1),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year - 16, 12, 31),
      title: AppLocalizations.of(context).dateOfBirth,
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _pickCountry() async {
    final t = AppLocalizations.of(context);
    final chosen = await showFrosted<String>(
      context: context,
      sheet: true,
      builder: (_) => _CountrySheet(countries: _countries(t), selected: _country),
    );
    if (chosen != null) setState(() => _country = chosen);
  }

  String get _dobLabel {
    final d = _dob;
    if (d == null) return '';
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const CoachBackdrop(),
          const GymBackdrop(),
          // A thin scrim under the title and the step header, which sit over the
          // brightest part of his artwork. It stops before the form starts.
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 300,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xF2050505), Color(0xD9050505), Color(0x00050505)],
                    stops: [0, 0.84, 1],
                  ),
                ),
              ),
            ),
          ),
          AuthSafeArea(
            child: Column(
              children: [
                const SizedBox(height: 32),
                SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => _step == 0
                            ? Navigator.of(context).maybePop()
                            : setState(() => _step--),
                        icon: const Icon(Icons.arrow_back, size: 20),
                        color: AppColors.textPrimary,
                      ),
                      Expanded(
                        child: Text(t.coachRegistration,
                            textAlign: TextAlign.center,
                            style: AppTypography.title.copyWith(fontSize: 17)),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
                  child: _StepHeader(step: _step, labels: [
                    t.stepPersonal,
                    t.stepProfessional,
                    t.stepVerification,
                  ]),
                ),
                const SizedBox(height: 42),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    children: [
                      if (_step == 0) ..._personal(t),
                      if (_step == 1) ..._professional(t),
                      if (_step == 2) ..._verification(t),
                    ],
                  ),
                ),
                // The action is pinned, not scrolled to: with a label above every
                // field the form is taller than one screen, and his reference has
                // the button in view while the fields are being filled.
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: CoachPillButton(
                    label: _step < 2 ? t.nextStep : t.submitApplication,
                    height: 54,
                    onPressed: !_canAdvance
                        ? null
                        : () {
                            if (_step < 2) {
                              setState(() => _step++);
                            } else {
                              widget.onSubmit?.call(_application);
                            }
                          },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _personal(AppLocalizations t) => [
        Text(t.personalInformation,
            style: AppTypography.title.copyWith(fontSize: 20, letterSpacing: -0.3)),
        const SizedBox(height: 3),
        Text(t.tellUsAboutYourself,
            style: AppTypography.subtitle.copyWith(fontSize: 13)),
        const SizedBox(height: 22),
        CoachField(
          icon: Icons.person_outline,
          label: t.fullName,
          controller: _name,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        CoachField(
          icon: Icons.mail_outline,
          label: t.emailAddress,
          controller: _email,
          keyboard: TextInputType.emailAddress,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        CoachField(
          icon: Icons.phone_outlined,
          label: t.phone,
          controller: _phone,
          keyboard: TextInputType.phone,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        CoachPickerField(
          icon: Icons.calendar_today_outlined,
          label: t.dateOfBirth,
          value: _dobLabel,
          onTap: _pickDate,
        ),
        const SizedBox(height: 12),
        CoachPickerField(
          icon: Icons.place_outlined,
          label: t.country,
          value: _country,
          onTap: _pickCountry,
        ),
      ];

  List<Widget> _professional(AppLocalizations t) => [
        Text(t.professionalInformation,
            style: AppTypography.title.copyWith(fontSize: 20, letterSpacing: -0.3)),
        const SizedBox(height: 3),
        Text(t.tellUsWhatYouCoach,
            style: AppTypography.subtitle.copyWith(fontSize: 13)),
        const SizedBox(height: 16),
        Text(t.specialities,
            style: AppTypography.caption.copyWith(
                fontSize: 11.5, color: AppColors.textDim, letterSpacing: 0.4)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (value, label) in _specialityOptions(t))
              GestureDetector(
                onTap: () => setState(() {
                  _specialities.contains(value)
                      ? _specialities.remove(value)
                      : _specialities.add(value);
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: _specialities.contains(value)
                        ? AppColors.wineDeep
                        : AppColors.surfaceSunken,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: _specialities.contains(value)
                            ? AppColors.red
                            : AppColors.surfaceRaised),
                  ),
                  child: Text(label,
                      style: AppTypography.label.copyWith(
                          fontSize: 12.5,
                          color: _specialities.contains(value)
                              ? AppColors.textPrimary
                              : AppColors.textSecondary)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        CoachField(
          icon: Icons.timeline,
          label: t.yearsExperience,
          controller: _years,
          keyboard: TextInputType.number,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        CoachField(
          icon: Icons.workspace_premium_outlined,
          label: t.certifications,
          controller: _certs,
        ),
        const SizedBox(height: 10),
        CoachField(
          icon: Icons.notes_outlined,
          label: t.bio,
          hint: t.bioHint,
          controller: _bio,
          lines: 2,
        ),
      ];

  /// The picked image's own bytes, or null for a PDF or nothing picked yet.
  Uint8List? get _thumbnail {
    final picked = _picked;
    if (picked == null || !picked.isImage) return null;
    return picked.bytes;
  }

  List<Widget> _verification(AppLocalizations t) => [
        Text(t.verificationTitle,
            style: AppTypography.title.copyWith(fontSize: 20, letterSpacing: -0.3)),
        const SizedBox(height: 3),
        Text(t.verificationBody,
            style: AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5)),
        const SizedBox(height: 22),
        ReceiptPicker(
          onTap: _pickDocument,
          pickLabel: t.uploadDocument,
          busyLabel: t.uploadingDocument,
          attachedLabel: t.documentAttached,
          readyLabel: t.receiptReady,
          changeLabel: t.change,
          thumbnail: _thumbnail,
          fileName: _documentName,
          picked: _document != null,
          busy: _picking,
          error: _documentError,
        ),
      ];
}

/// Numbered circles joined by a line, the first one red while it is the step
/// being filled. His header, kept as a widget so all three steps share it.
class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step, required this.labels});

  final int step;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0)
            Expanded(
              // The connector reaches both circles: the row is laid out from
              // the top, so its offset is half the circle's height.
              child: Padding(
                padding: const EdgeInsets.only(top: 17, left: 2, right: 2),
                child: Container(
                  height: 2.5,
                  color: step >= i ? AppColors.red : AppColors.lineSoft,
                ),
              ),
            ),
          Column(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: step == i ? AppColors.red : AppColors.surfaceDeep,
                  shape: BoxShape.circle,
                  border: Border.all(
                      width: 1.4,
                      color: step == i
                          ? AppColors.red
                          : step > i
                              ? AppColors.red.withValues(alpha: 0.65)
                              : AppColors.textSecondary.withValues(alpha: 0.45)),
                ),
                child: step > i
                    ? const Icon(Icons.check, size: 17, color: Colors.white)
                    : Text('${i + 1}',
                        style: AppTypography.caption.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: step == i ? Colors.white : AppColors.textPrimary)),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: 96,
                child: Text(labels[i],
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.copyWith(
                        fontSize: 12,
                        height: 1.15,
                        fontWeight: step == i ? FontWeight.w700 : FontWeight.w500,
                        color: step == i ? AppColors.textPrimary : AppColors.textSecondary)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The country list, on the same frosted panel as the date picker so the two
/// pickers read as one system.
class _CountrySheet extends StatefulWidget {
  const _CountrySheet({required this.countries, this.selected});

  /// Stored value and the word for it in the current language.
  final List<(String, String)> countries;
  final String? selected;

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final q = _query.text.trim().toLowerCase();
    final shown = q.isEmpty
        ? widget.countries
        : widget.countries
            .where((c) => c.$2.toLowerCase().contains(q) || c.$1.toLowerCase().contains(q))
            .toList();

    return FrostedPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(t.chooseCountry,
                      style: AppTypography.sectionTitle.copyWith(fontSize: 15)),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  behavior: HitTestBehavior.opaque,
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(Icons.close, size: 18, color: AppColors.textDim),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceSunken,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.surfaceRaised),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, size: 17, color: AppColors.textMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _query,
                      onChanged: (_) => setState(() {}),
                      style: AppTypography.bodyText.copyWith(fontSize: 14),
                      cursorColor: AppColors.red,
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: t.searchCountries,
                        hintStyle:
                            const TextStyle(color: AppColors.placeholder, fontSize: 13.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: shown.length,
              itemBuilder: (context, i) {
                final (value, label) = shown[i];
                final selected = value == widget.selected;
                return InkWell(
                  onTap: () => Navigator.of(context).pop(value),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(label,
                              style: AppTypography.bodyText.copyWith(
                                  fontSize: 14,
                                  color: selected
                                      ? AppColors.red
                                      : AppColors.textPrimary)),
                        ),
                        if (selected)
                          const Icon(Icons.check, size: 16, color: AppColors.red),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
