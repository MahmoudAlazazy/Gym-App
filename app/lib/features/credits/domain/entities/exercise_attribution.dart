/// One third-party exercise data source, as the credits screen lists it.
///
/// Filled from `public.exercise_catalogue.source`, `source_license` and
/// `source_attribution`, so the licence shown is the one attached to the rows
/// actually in the database rather than a line typed into the app.
class ExerciseAttribution {
  const ExerciseAttribution({
    required this.source,
    required this.licence,
    this.notice,
  });

  final String source;
  final String licence;

  /// The notice the licence asks to be shown, when the data carries one.
  final String? notice;

  /// True when the licence obliges the app to show a notice and the data has
  /// none, which is a gap the screen states rather than hides.
  bool get noticeMissing => notice == null || notice!.trim().isEmpty;
}
