import '../../../core/network/api_client.dart';
import '../domain/repositories/water_repository.dart';
import '../domain/water_day.dart';

/// Today's water, on the API.
///
/// The day is the server's, not the phone's: the count turns over at Cairo
/// midnight, so a phone in another timezone still sees the same day he does.
class ApiWaterRepository implements WaterRepository {
  ApiWaterRepository(this._api);

  final ApiClient _api;

  static const String _path = '/api/v1/client/water';

  @override
  Future<WaterDay> read() async {
    final data = await _api.get(_path);
    return WaterDay.fromJson(data);
  }

  /// Writes the whole count, not a delta: two taps in a row cannot add up to
  /// three cups, and the answer is the server's own number.
  @override
  Future<WaterDay> setCups(int cups) async {
    final data = await _api.put(_path, body: {'cups': cups});
    return WaterDay.fromJson(data);
  }
}
