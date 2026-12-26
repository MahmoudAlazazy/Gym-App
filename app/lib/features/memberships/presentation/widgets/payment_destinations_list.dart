import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../domain/entities/client_plan_access.dart';

/// Where the money is sent, above the receipt upload.
///
/// The list comes from the admin's settings: a number is never written here, so
/// a new destination is a row he adds and both apps draw it without a release.
class PaymentDestinationsList extends StatelessWidget {
  const PaymentDestinationsList({super.key, required this.destinations});

  final List<PaymentDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (destinations.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.paymentSendTo, style: AppTypography.title.copyWith(fontSize: 15)),
        const SizedBox(height: 4),
        Text(
          l.paymentSendToHint,
          style: AppTypography.subtitle.copyWith(fontSize: 11, color: AppColors.textDim),
        ),
        const SizedBox(height: 10),
        for (final destination in destinations)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(destination.label, style: AppTypography.subtitle),
                  Text(
                    destination.value,
                    // A number is read left to right even in an Arabic screen.
                    textDirection: TextDirection.ltr,
                    style: AppTypography.title.copyWith(fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
