import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/coach_error_text.dart';
import '../../../../core/services/document_picker.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/auth_surface.dart';
import '../../../../core/ui/widgets/receipt_picker.dart';
import '../widgets/payment_destinations.dart';
import '../../../../core/di/app_scope.dart';
import '../../domain/entities/coach_application.dart';
import '../coach_registration_cubit.dart';
import '../widgets/coach_decor.dart';
import '../widgets/registration_country_sheet.dart';
import '../widgets/registration_step_header.dart';
import '../widgets/coach_fields.dart';
import '../widgets/frosted_date_picker.dart';
import '../widgets/frosted_overlay.dart';

part 'coach_registration_screen_actions.dart';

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

  late final CoachRegistrationCubit _cubit = CoachRegistrationCubit(
    initial: widget.initial,
    initialStep: widget.initialStep,
    initialEmail: widget.initialEmail,
  );
  late final _name = TextEditingController(text: widget.initial?.fullName ?? '');
  late final _email = TextEditingController(
      text: widget.initial?.email ?? widget.initialEmail ?? '');
  late final _phone = TextEditingController(text: widget.initial?.phone ?? '');
  late final _years = TextEditingController(
      text: widget.initial?.yearsExperience?.toString() ?? '');
  late final _certs = TextEditingController(text: widget.initial?.certifications ?? '');
  late final _bio = TextEditingController(text: widget.initial?.bio ?? '');
  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _years, _certs, _bio]) {
      c.dispose();
    }
    _cubit.close();
    super.dispose();
  }

  String _dobLabel(DateTime? d) {
    if (d == null) return '';
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return BlocBuilder<CoachRegistrationCubit, CoachRegistrationState>(
      bloc: _cubit,
      builder: (context, state) => _screen(t, state),
    );
  }

  Widget _screen(AppLocalizations t, CoachRegistrationState state) {
    final step = state.step;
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
                        onPressed: () =>
                            step == 0 ? Navigator.of(context).maybePop() : _cubit.back(),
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
                  child: RegistrationStepHeader(step: step, labels: [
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
                      if (step == 0) ..._personal(t, state),
                      if (step == 1) ..._professional(t, state),
                      if (step == 2) ..._verification(t, state),
                    ],
                  ),
                ),
                // The action is pinned, not scrolled to: with a label above every
                // field the form is taller than one screen, and his reference has
                // the button in view while the fields are being filled.
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: CoachPillButton(
                    label: step < 2 ? t.nextStep : t.submitApplication,
                    height: 54,
                    onPressed: !_cubit.canAdvance
                        ? null
                        : () {
                            if (step < 2) {
                              _cubit.next();
                            } else {
                              widget.onSubmit?.call(_cubit.application);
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

  List<Widget> _personal(AppLocalizations t, CoachRegistrationState state) => [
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
          onChanged: _cubit.setName,
        ),
        const SizedBox(height: 12),
        CoachField(
          icon: Icons.mail_outline,
          label: t.emailAddress,
          controller: _email,
          keyboard: TextInputType.emailAddress,
          onChanged: _cubit.setEmail,
        ),
        const SizedBox(height: 12),
        CoachField(
          icon: Icons.phone_outlined,
          label: t.phone,
          controller: _phone,
          keyboard: TextInputType.phone,
          onChanged: _cubit.setPhone,
        ),
        const SizedBox(height: 12),
        CoachPickerField(
          icon: Icons.calendar_today_outlined,
          label: t.dateOfBirth,
          value: _dobLabel(state.dateOfBirth),
          onTap: _pickDate,
        ),
        const SizedBox(height: 12),
        CoachPickerField(
          icon: Icons.place_outlined,
          label: t.country,
          value: state.country,
          onTap: _pickCountry,
        ),
      ];

  List<Widget> _professional(AppLocalizations t, CoachRegistrationState state) => [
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
                onTap: () => _cubit.toggleSpeciality(value),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: state.specialities.contains(value)
                        ? AppColors.wineDeep
                        : AppColors.surfaceSunken,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: state.specialities.contains(value)
                            ? AppColors.red
                            : AppColors.surfaceRaised),
                  ),
                  child: Text(label,
                      style: AppTypography.label.copyWith(
                          fontSize: 12.5,
                          color: state.specialities.contains(value)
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
          onChanged: _cubit.setYears,
        ),
        const SizedBox(height: 10),
        CoachField(
          icon: Icons.workspace_premium_outlined,
          label: t.certifications,
          controller: _certs,
          onChanged: _cubit.setCertifications,
        ),
        const SizedBox(height: 10),
        CoachField(
          icon: Icons.notes_outlined,
          label: t.bio,
          hint: t.bioHint,
          controller: _bio,
          lines: 2,
          onChanged: _cubit.setBio,
        ),
      ];

  /// The picked image's own bytes, or null for a PDF or nothing picked yet.
  Uint8List? _thumbnail(StoredDocument? picked) {
    if (picked == null || !picked.isImage) return null;
    return picked.bytes;
  }

  List<Widget> _verification(AppLocalizations t, CoachRegistrationState state) => [
        Text(t.verificationTitle,
            style: AppTypography.title.copyWith(fontSize: 20, letterSpacing: -0.3)),
        const SizedBox(height: 3),
        Text(t.verificationBody,
            style: AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5)),
        const SizedBox(height: 18),
        // Where the money goes, before he uploads the proof of it. A screen
        // drawn without a scope - a preview, a golden - shows no numbers rather
        // than throwing on the way to the upload it is there to explain.
        if (AppScope.maybeOf(context)?.api != null) ...[
          PaymentDestinationsSection(
            source: PaymentDestinationsSource(AppScope.maybeOf(context)!.api!),
          ),
          const SizedBox(height: 18),
        ],
        ReceiptPicker(
          onTap: _pickDocument,
          pickLabel: t.uploadDocument,
          busyLabel: t.uploadingDocument,
          attachedLabel: t.documentAttached,
          readyLabel: t.receiptReady,
          changeLabel: t.change,
          thumbnail: _thumbnail(state.picked),
          fileName: state.documentName,
          picked: state.verificationPath != null,
          busy: state.picking,
          error: state.documentError,
        ),
      ];
}

/// Numbered circles joined by a line, the first one red while it is the step
/// being filled. His header, kept as a widget so all three steps share it.
