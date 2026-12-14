/// A meal in one coach's own library.
///
/// The library belongs to a coach: his clients on an active subscription can
/// read it, and only he can write it. A meal either comes from the global
/// catalogue ([sourceFdcId]), from a barcode lookup through Open Food Facts
/// ([barcode]), or from the coach's own numbers.
class CoachMeal {
  const CoachMeal({
    required this.id,
    required this.coachId,
    required this.nameEn,
    required this.kcal,
    this.nameAr,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.photoPath,
    this.barcode,
    this.sourceFdcId,
  });

  final String id;
  final String coachId;
  final String nameEn;
  final String? nameAr;
  final double kcal;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;

  /// Path in the meals storage bucket, when the coach gave it a photo.
  final String? photoPath;

  /// The product barcode this meal was looked up from, when it was.
  final String? barcode;

  /// The catalogue row this meal was copied from, when it was.
  final int? sourceFdcId;

  String get displayName => nameAr ?? nameEn;
}
