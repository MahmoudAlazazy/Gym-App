import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/coach.dart';
import 'coach_data_source.dart';

/// The coach directory over the FIT CLUB API.
///
/// The API already applies the directory rule - a coach is listed only when an
/// admin approved him and he is marked listed - so this side does not filter
/// again. The cheapest active plan comes with each card as `from_price_cents`,
/// which is what the card shows instead of a price the client cannot buy.
class ApiCoachDataSource implements CoachDataSource {
  const ApiCoachDataSource(this._api);

  final ApiClient _api;

  double _num(Object? v, [double fallback = 0]) => v is num
      ? v.toDouble()
      : (v is String ? double.tryParse(v) ?? fallback : fallback);

  int? _int(Object? v) =>
      v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);

  Coach _coach(Map<String, dynamic> row) => Coach(
        id: row['id'] as String,
        headline: row['headline'] as String? ?? '',
        bio: (row['bio'] as String?)?.trim().isEmpty == true
            ? null
            : row['bio'] as String?,
        displayName: row['full_name'] as String?,
        specialty: row['specialty'] as String?,
        yearsExperience: _int(row['years_experience']),
        rating: _num(row['rating'], 5),
        reviewsCount: _int(row['reviews_count']) ?? 0,
        clientsCount: _int(row['clients_count']) ?? 0,
        sessionsPerWeek: (row['sessions_per_week'] as num?)?.toDouble(),
        // A coach who uploaded one picture has one picture: the card and the
        // hero both use whatever he gave, so neither is ever empty because the
        // other column happened to be null.
        avatarUrl: (row['avatar_url'] ?? row['cover_url']) as String?,
        coverUrl: (row['cover_url'] ?? row['avatar_url']) as String?,
        priceMinor: _int(row['from_price_cents'] ?? row['price_cents']),
        isSubscribed: row['is_subscribed'] == true,
      );

  @override
  Future<List<Coach>> listed(
      {String? query, String? specialty, int limit = 50}) async {
    final data = await _api.get('/api/v1/client/coaches', query: {
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (specialty != null && specialty.isNotEmpty) 'specialty': specialty,
      'limit': limit,
    });
    final items = data is Map<String, dynamic> ? data['items'] : null;
    return [
      for (final row in (items as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>())
        _coach(row),
    ];
  }

  @override
  Future<Coach?> byId(String id) async {
    final Object? data;
    try {
      data = await _api.get('/api/v1/client/coaches/$id');
    } on AppException catch (error) {
      // A coach who is not in the directory is absent, not an error the screen
      // should shout about: the same answer the local read gave for no rows.
      if (error.code == 'not_found' || error.code == 'http_404') return null;
      rethrow;
    }
    if (data is! Map<String, dynamic>) return null;
    final coach = data['coach'];
    if (coach is! Map<String, dynamic>) return null;
    final plans = data['plans'];
    final cheapest = (plans as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map((p) => _int(p['price_cents']))
        .whereType<int>()
        .fold<int?>(
            null, (best, price) => best == null || price < best ? price : best);
    return _coach({...coach, 'from_price_cents': cheapest});
  }
}
