import '../../../../core/network/api_client.dart';
import '../../domain/favourites_source.dart';

/// The exercises he saved, on the server.
///
/// The saved set is the account's, not the phone's: the same list opens on any
/// device he signs into, and the row is one per exercise so a second tap cannot
/// make a second favourite.
class ApiFavouritesSource implements FavouritesSource {
  const ApiFavouritesSource(this._api);

  final ApiClient _api;

  static const String _path = '/api/v1/client/favourites';

  @override
  Future<Set<String>> ids() async {
    final data = await _api.get(_path);
    final items = data is Map<String, dynamic>
        ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
        : const <dynamic>[];
    return {
      for (final row in items.whereType<Map<String, dynamic>>())
        if (row['exercise_id'] is String) row['exercise_id'] as String,
    };
  }

  @override
  Future<void> add(String exerciseId) => _api.post('$_path/$exerciseId');

  @override
  Future<void> remove(String exerciseId) => _api.delete('$_path/$exerciseId');
}
