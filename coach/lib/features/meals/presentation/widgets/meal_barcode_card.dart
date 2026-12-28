import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/forward_arrow.dart';
import '../../../../core/ui/widgets/script_text.dart';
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.qr_code_2_rounded,
                  size: 18, color: AppColors.red),
              const SizedBox(width: 9),
              Expanded(
                child: ScriptText(l.barcodeLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sectionTitle
                        .copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 44,
            padding: const EdgeInsetsDirectional.only(start: 12, end: 5),
            decoration: BoxDecoration(
              color: AppColors.surfaceDeep,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Row(
              children: [
                const Icon(Icons.view_week_rounded,
                    size: 17, color: AppColors.textDim),
                const SizedBox(width: 9),
                Expanded(
                  child: TextField(
                    key: const ValueKey<String>('meal-barcode'),
                    controller: controller,
                    onChanged: onChanged,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.start,
                    style: AppTypography.bodyText
                        .copyWith(fontSize: 13.5, fontWeight: FontWeight.w500),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      hintText: l.barcodeHint,
                      hintStyle: AppTypography.bodyText.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          color: AppColors.placeholder),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                // The scanner the design shows: there is no camera scanning in
                // this build, so it runs the same Open Food Facts lookup the
                // field does rather than pretending to scan.
                GestureDetector(
                  onTap: lookingUp ? null : onLookUp,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: lookingUp
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                                strokeWidth: 1.6, color: AppColors.red),
                          )
                        : const Icon(Icons.qr_code_scanner_rounded,
                            size: 17, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onPickCatalogue,
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.hairlineStrong),
              ),
              child: Row(
                children: [
                  const Icon(Icons.menu_book_rounded,
                      size: 17, color: Colors.white),
                  Expanded(
                    child: Center(
                      child: ScriptText(l.chooseCatalogue,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.label.copyWith(
                              fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const DrillChevron(size: 16, color: AppColors.textSecondary),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
