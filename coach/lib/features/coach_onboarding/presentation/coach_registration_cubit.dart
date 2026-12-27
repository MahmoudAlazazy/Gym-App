import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/document_picker.dart';
import '../domain/coach_application_form.dart';
import '../domain/entities/coach_application.dart';

/// The three-step registration form as it is being filled in: which step, what
/// is typed, the two pickers, the specialities, and the document.
class CoachRegistrationState {
  const CoachRegistrationState({
    this.step = 0,
    this.fullName = '',
    this.email = '',
    this.phone = '',
    this.yearsExperience = '',
    this.certifications = '',
    this.bio = '',
    this.dateOfBirth,
    this.country,
    this.specialities = const {},
    this.verificationPath,
    this.documentName,
    this.picked,
    this.documentError,
    this.picking = false,
  });

  final int step;

  final String fullName;
  final String email;
  final String phone;
  final String yearsExperience;
  final String certifications;
  final String bio;

  final DateTime? dateOfBirth;
  final String? country;
  final Set<String> specialities;

  /// Where the document is: the path already on the application, or the local
  /// marker the flow fills in when it uploads.
  final String? verificationPath;
  final String? documentName;
  final StoredDocument? picked;
  final String? documentError;
  final bool picking;

  CoachRegistrationState copyWith({
    int? step,
    String? fullName,
    String? email,
    String? phone,
    String? yearsExperience,
    String? certifications,
    String? bio,
    DateTime? dateOfBirth,
    String? country,
    Set<String>? specialities,
    String? verificationPath,
    String? documentName,
    StoredDocument? picked,
    String? documentError,
    bool clearDocumentError = false,
    bool? picking,
  }) =>
      CoachRegistrationState(
        step: step ?? this.step,
        fullName: fullName ?? this.fullName,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        yearsExperience: yearsExperience ?? this.yearsExperience,
        certifications: certifications ?? this.certifications,
        bio: bio ?? this.bio,
        dateOfBirth: dateOfBirth ?? this.dateOfBirth,
        country: country ?? this.country,
        specialities: specialities ?? this.specialities,
        verificationPath: verificationPath ?? this.verificationPath,
        documentName: documentName ?? this.documentName,
        picked: picked ?? this.picked,
        documentError: clearDocumentError ? null : (documentError ?? this.documentError),
        picking: picking ?? this.picking,
      );
}

/// The registration form, filled in and stepped through.
///
/// The text controllers and the two system pickers stay with the widget; what is
/// here is what he has typed so far, which step he is on, and whether the step's
/// own rule lets him leave it. The rules are the form's
/// (coach_application_form.dart); this only keeps it in step with the fields.
class CoachRegistrationCubit extends Cubit<CoachRegistrationState> {
  CoachRegistrationCubit({
    CoachApplication? initial,
    int initialStep = 0,
    String? initialEmail,
  }) : super(_from(initial, initialStep, initialEmail));

  static CoachRegistrationState _from(
    CoachApplication? initial,
    int initialStep,
    String? initialEmail,
  ) =>
      CoachRegistrationState(
        step: initialStep,
        fullName: initial?.fullName ?? '',
        email: initial?.email ?? initialEmail ?? '',
        phone: initial?.phone ?? '',
        yearsExperience: initial?.yearsExperience?.toString() ?? '',
        certifications: initial?.certifications ?? '',
        bio: initial?.bio ?? '',
        dateOfBirth: initial?.dateOfBirth,
        country: initial?.country,
        specialities: {...?initial?.specialities},
        verificationPath: initial?.verificationPath,
      );

  /// The form the API takes, kept in step with what is on screen.
  CoachApplicationForm get _form => CoachApplicationForm()
    ..fullName = state.fullName
    ..email = state.email
    ..phone = state.phone
    ..yearsExperience = state.yearsExperience
    ..certifications = state.certifications
    ..bio = state.bio
    ..dateOfBirth = state.dateOfBirth
    ..country = state.country
    ..specialities = state.specialities.toSet()
    ..verificationPath = state.verificationPath;

  /// Whether the button at the bottom is live: the step's own rule.
  bool get canAdvance => _form.canAdvanceFrom(state.step);

  CoachApplication get application => _form.toApplication();

  void setName(String value) => emit(state.copyWith(fullName: value));
  void setEmail(String value) => emit(state.copyWith(email: value));
  void setPhone(String value) => emit(state.copyWith(phone: value));
  void setYears(String value) => emit(state.copyWith(yearsExperience: value));
  void setCertifications(String value) => emit(state.copyWith(certifications: value));
  void setBio(String value) => emit(state.copyWith(bio: value));
  void setDateOfBirth(DateTime date) => emit(state.copyWith(dateOfBirth: date));
  void setCountry(String country) => emit(state.copyWith(country: country));

  void toggleSpeciality(String value) {
    final next = {...state.specialities};
    next.contains(value) ? next.remove(value) : next.add(value);
    emit(state.copyWith(specialities: next));
  }

  /// Next, or back a step. The first step's back arrow leaves the screen; the
  /// widget decides that, this only counts.
  void next() {
    if (state.step < 2) emit(state.copyWith(step: state.step + 1));
  }

  void back() {
    if (state.step > 0) emit(state.copyWith(step: state.step - 1));
  }

  /// Picks the document. The picker itself is the widget's; the file it returns
  /// and the wait around it are kept here.
  Future<void> pickDocument(
    Future<StoredDocument?> Function() pick, {
    required String Function(Object error) errorText,
  }) async {
    if (state.picking) return;
    emit(state.copyWith(picking: true, clearDocumentError: true));
    try {
      final stored = await pick();
      if (isClosed) return;
      emit(state.copyWith(
        picking: false,
        verificationPath: stored?.path,
        documentName: stored?.name,
        picked: stored,
      ));
    } catch (error) {
      if (isClosed) return;
      // A file the phone would not open is the file's answer, not the account's:
      // the sentence says which one it was.
      emit(state.copyWith(picking: false, documentError: errorText(error)));
    }
  }
}
