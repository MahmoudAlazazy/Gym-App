import 'package:gym_app/l10n/generated/app_localizations.dart';

/// A coach's specialty, in the language the screen is speaking.
///
/// The directory stores the six categories it knows as lower-case English keys,
/// which is right for filtering and wrong for reading: an Arabic page that says
/// "Strength" under a name is the defect he flagged. A coach who wrote his own
/// sentence keeps it exactly as he wrote it, in his own language.
String specialtyLabel(AppLocalizations l, String? value) {
  final raw = value?.trim() ?? '';
  if (raw.isEmpty) return '';
  switch (raw.toLowerCase()) {
    case 'strength':
      return l.specialtyStrength;
    case 'cardio':
      return l.specialtyCardio;
    case 'yoga':
      return l.specialtyYoga;
    case 'boxing':
      return l.specialtyBoxing;
    case 'nutrition':
      return l.specialtyNutrition;
    case 'rehab':
      return l.specialtyRehab;
    default:
      return raw;
  }
}
