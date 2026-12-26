import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// One place money can be sent, as the admin set it.
///
/// The number is data: it comes from the platform's settings, so a coach reading
/// this screen never sees a number that shipped inside the app.
class PaymentDestination {
  const PaymentDestination({required this.kind, required this.label, required this.value});

  final String kind;
  final String label;
  final String value;

  factory PaymentDestination.fromJson(Map<String, dynamic> json) => PaymentDestination(
        kind: json['kind'] as String? ?? 'other',
        label: json['label'] as String? ?? '',
        value: json['value'] as String? ?? '',
      );
}

/// Where the coach sends his payment, read over the API.
class PaymentDestinationsSource {
  const PaymentDestinationsSource(this._api);

  final ApiClient _api;

  Future<List<PaymentDestination>> read() async {
    final data = await _api.get('/api/v1/payment-destinations');
    final rows = data is Map<String, dynamic>
        ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
        : const <dynamic>[];
    return [
      for (final row in rows)
        if (row is Map<String, dynamic>) PaymentDestination.fromJson(row),
    ];
  }
}

/// The list itself, above the document upload.
///
/// An empty list draws nothing: a screen with no destinations is a screen the
/// admin has not filled in, not a screen that should invent one.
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

/// Reads the list once and draws it: the registration screen has enough state of
/// its own without a second copy of this.
class PaymentDestinationsSection extends StatefulWidget {
  const PaymentDestinationsSection({super.key, required this.source});

  final PaymentDestinationsSource source;

  @override
  State<PaymentDestinationsSection> createState() => _PaymentDestinationsSectionState();
}

class _PaymentDestinationsSectionState extends State<PaymentDestinationsSection> {
  List<PaymentDestination> _rows = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await widget.source.read();
      if (!mounted) return;
      setState(() => _rows = rows);
    } catch (_) {
      // A list that failed to load must not block the upload below it.
    }
  }

  @override
  Widget build(BuildContext context) => PaymentDestinationsList(destinations: _rows);
}
