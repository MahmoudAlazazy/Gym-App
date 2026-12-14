/// One clip the client sent his coach to check his form.
class FormCheckClip {
  const FormCheckClip({
    required this.exerciseName,
    required this.storagePath,
    this.sentAt,
  });

  final String exerciseName;
  final String storagePath;
  final DateTime? sentAt;
}
