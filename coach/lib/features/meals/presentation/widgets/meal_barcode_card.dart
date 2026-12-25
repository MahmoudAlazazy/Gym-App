import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// The barcode card: type the number, look it up, or pick from the catalogue.
class MealBarcodeCard extends StatelessWidget {
  const MealBarcodeCard({
    super.key,
    required this.controller,
    this.onChanged,
    required this.lookingUp,
    required this.onLookUp,
    required this.onPickCatalogue,
  });

  final TextEditingController controller;

  /// What was typed, so the screen's own state knows the code before a lookup.
  final ValueChanged<String>? onChanged;

  final bool lookingUp;
  final VoidCallback onLookUp;
  final VoidCallback onPickCatalogue;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SectionCard(
      title: l.barcodeLabel,
      child: Column(
        children: [
          CoachField(
            label: l.barcodeLabel,
            controller: controller,
            onChanged: onChanged,
            keyboardType: TextInputType.number,
            hint: '6221034100706',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: lookingUp ? null : onLookUp,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.hairlineStrong),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: lookingUp
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              strokeWidth: 1.6, color: AppColors.red),
                        )
                      : const Icon(Icons.qr_code_scanner_rounded,
                          size: 17, color: AppColors.textSecondary),
                  label: ScriptText(l.barcodeLookup,
                      style: AppTypography.label.copyWith(fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPickCatalogue,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.hairlineStrong),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.menu_book_outlined,
                      size: 17, color: AppColors.textSecondary),
                  label: ScriptText(l.fromCatalogue,
                      style: AppTypography.label.copyWith(fontSize: 12.5)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
