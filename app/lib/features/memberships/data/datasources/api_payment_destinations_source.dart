import '../../../../core/network/api_client.dart';
import '../../domain/entities/client_plan_access.dart';

/// Where the money is sent, over the FIT CLUB API.
///
/// The admin keeps this list in settings; the app never carries a number of its
/// own, so adding a fourth destination is his change and needs no release.
class ApiPaymentDestinationsSource {
  const ApiPaymentDestinationsSource(this._api);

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
