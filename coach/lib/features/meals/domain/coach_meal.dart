/// A meal in the coach's own library (`coach_meals`). The numbers are what he
/// typed or what he picked from the catalogue; nothing is estimated here.
class CoachMeal {
  const CoachMeal({
    required this.id,
    required this.nameEn,
    this.nameAr,
    required this.kcal,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.photoPath,
    this.barcode,
    this.sourceFdcId,
    this.createdAt,
  });

  final String id;
  final String nameEn;
  final String? nameAr;
  final double kcal;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
  final String? photoPath;
  final String? barcode;
  final int? sourceFdcId;
  final DateTime? createdAt;

  String displayName(bool arabicFirst) {
    final ar = nameAr?.trim();
    if (arabicFirst && ar != null && ar.isNotEmpty) return ar;
    return nameEn;
  }
}

/// What the coach is about to save: an id when editing, none when creating.
class CoachMealDraft {
  const CoachMealDraft({
    this.id,
    required this.nameEn,
    this.nameAr,
    required this.kcal,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.photoPath,
    this.barcode,
    this.sourceFdcId,
  });

  final String? id;
  final String nameEn;
  final String? nameAr;
  final double kcal;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
  final String? photoPath;
  final String? barcode;
  final int? sourceFdcId;
}

/// One row of the global food catalogue (USDA FoodData Central), per 100 g.
class CatalogueFood {
  const CatalogueFood({
    required this.fdcId,
    required this.nameEn,
    this.nameAr,
    required this.kcal,
    this.proteinG,
    this.carbsG,
    this.fatG,
  });

  final int fdcId;
  final String nameEn;
  final String? nameAr;
  final double kcal;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;

  String get displayName {
    final ar = nameAr?.trim();
    return (ar == null || ar.isEmpty) ? nameEn : '$nameEn · $ar';
  }
}

/// One product from Open Food Facts, looked up by barcode. Only the one product
/// the coach scanned is read; nothing is imported.
class BarcodeProduct {
  const BarcodeProduct({
    required this.barcode,
    required this.name,
    this.brand,
    this.kcalPer100g,
    this.proteinPer100g,
    this.carbsPer100g,
    this.fatPer100g,
    this.imageUrl,
  });

  final String barcode;
  final String name;
  final String? brand;
  final double? kcalPer100g;
  final double? proteinPer100g;
  final double? carbsPer100g;
  final double? fatPer100g;
  final String? imageUrl;
}
