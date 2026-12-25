part of 'coach_registration_screen.dart';

/// The parts of the registration form that are work rather than layout: keeping
/// the form in step with the fields, and the three pickers.
extension _CoachRegistrationActions on _CoachRegistrationScreenState {
  void _syncForm() {
    _form
      ..fullName = _name.text
      ..email = _email.text
      ..phone = _phone.text
      ..yearsExperience = _years.text
      ..certifications = _certs.text
      ..bio = _bio.text
      ..dateOfBirth = _dob
      ..country = _country
      ..specialities = _specialities.toSet()
      ..verificationPath = _document;
  }

  CoachApplication get _application {
    _syncForm();
    return _form.toApplication();
  }

  bool get _canAdvance {
    _syncForm();
    return _form.canAdvanceFrom(_step);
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
      builder: (_) => RegistrationCountrySheet(countries: _countries(t), selected: _country),
    );
    if (chosen != null) setState(() => _country = chosen);
  }
}
