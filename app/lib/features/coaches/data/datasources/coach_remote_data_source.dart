import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/coach.dart';

/// `public.coaches`, the listed directory.
///
/// The coach's name is not selected from `profiles` here: an unauthenticated or
/// ordinary client cannot read that table, which is correct, so the directory
/// carries its own display name. Until the column exists the name is null and
/// the card shows a placeholder.
class CoachRemoteDataSource {
  const CoachRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const _columns =
      'id, display_name, headline, specialty, years_experience, rating, '
      'reviews_count, clients_count, cover_url, avatar_url';

  /// The same columns without `display_name`, for a project that has not run
  /// the delta that adds it yet. Postgres answers 42703 for a column that does
  /// not exist, and that is the only case this fallback covers.
  static const _columnsLegacy =
      'id, headline, specialty, years_experience, rating, reviews_count, '
      'clients_count, cover_url';

  Future<List<Coach>> listed(
      {String? query, String? specialty, int limit = 50}) async {
    Future<List<Map<String, dynamic>>> run(String columns) {
      var request =
          _client.from('coaches').select(columns).eq('is_listed', true);
      if (specialty != null && specialty.isNotEmpty) {
        request = request.eq('specialty', specialty);
      }
      if (query != null && query.trim().isNotEmpty) {
        request = request.ilike('headline', '%${query.trim()}%');
      }
      return request.limit(limit);
    }

    try {
      return (await run(_columns)).map(_map).toList();
    } on PostgrestException catch (e) {
      if (e.code != '42703') rethrow; // not a missing column
      return (await run(_columnsLegacy)).map(_map).toList();
    }
  }

  Future<Coach?> byId(String id) async {
    Future<List<Map<String, dynamic>>> run(String columns) =>
        _client.from('coaches').select(columns).eq('id', id).limit(1);

    List<Map<String, dynamic>> rows;
    try {
      rows = await run(_columns);
    } on PostgrestException catch (e) {
      if (e.code != '42703') rethrow;
      rows = await run(_columnsLegacy);
    }
    if (rows.isEmpty) return null;
    return _map(rows.first);
  }

  Coach _map(Map<String, dynamic> r) => Coach(
        id: r['id'] as String,
        displayName: r['display_name'] as String?,
        headline: r['headline'] as String?,
        specialty: r['specialty'] as String?,
        yearsExperience: r['years_experience'] as int?,
        rating: (r['rating'] as num?)?.toDouble() ?? 5.0,
        reviewsCount: (r['reviews_count'] as int?) ?? 0,
        clientsCount: (r['clients_count'] as int?) ?? 0,
        avatarUrl: r['avatar_url'] as String?,
        coverUrl: r['cover_url'] as String?,
      );
}
