import '../../../../core/network/api_client.dart';
import '../../domain/entities/client_plan_access.dart';

/// The client's own plan over the FIT CLUB API.
///
/// Reading it starts the trial on the server the first time, so this call is not
/// a side-effect-free read and the screen must not fire it more than once per
/// visit. Subscribing records a client -> platform payment on the API; the app
/// never writes money itself.
class ApiClientPlanSource {
  const ApiClientPlanSource(this._api);

  final ApiClient _api;

  Future<ClientPlanPage> read() async {
    final data = await _api.get('/api/v1/client/plan');
    return ClientPlanPage.fromJson(data is Map<String, dynamic> ? data : const <String, dynamic>{});
  }

  Future<ClientPlanPage> subscribe(String planId) async {
    final data = await _api.post('/api/v1/client/plan/subscribe', body: {'plan_id': planId});
    return ClientPlanPage.fromJson(data is Map<String, dynamic> ? data : const <String, dynamic>{});
  }
}
