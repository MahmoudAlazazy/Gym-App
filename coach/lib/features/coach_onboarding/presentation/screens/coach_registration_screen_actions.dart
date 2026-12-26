part of 'coach_registration_screen.dart';

/// The parts of the registration form that are work rather than layout: keeping
/// the form in step with the fields, and the three pickers.
extension _CoachRegistrationActions on _CoachRegistrationScreenState {
  Future<void> _pickDocument() async {
    final pick = widget.onPickDocument;
    if (pick == null || _cubit.state.picking) return;
    final t = AppLocalizations.of(context);
    await _cubit.pickDocument(
      pick,
      errorText: (error) {
        if (kDebugMode) debugPrint('coach document pick failed: $error');
        return coachErrorText(t, error);
      },
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showFrostedDatePicker(
      context: context,
      initialDate: _cubit.state.dateOfBirth ?? DateTime(now.year - 25, 1, 1),
      firstDate: DateTime(1940),
      lastDate: DateTime(now.year - 16, 12, 31),
      title: AppLocalizations.of(context).dateOfBirth,
    );
    if (picked != null) _cubit.setDateOfBirth(picked);
  }

  Future<void> _pickCountry() async {
    final t = AppLocalizations.of(context);
    final chosen = await showFrosted<String>(
      context: context,
      sheet: true,
      builder: (_) => RegistrationCountrySheet(countries: _countries(t), selected: _cubit.state.country),
    );
    if (chosen != null) _cubit.setCountry(chosen);
  }
}
