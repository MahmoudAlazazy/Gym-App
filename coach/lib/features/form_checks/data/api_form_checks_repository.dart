import '../../../core/network/api_client.dart';
import '../domain/form_check.dart';
import 'form_checks_repository.dart';
import '../../../core/utils/json_value.dart';

/// Form-check clips through the FIT CLUB API.
class ApiFormChecksRepository implements FormChecksRepository {
  ApiFormChecksRepository(this._api);

  final ApiClient _api;

  int? _int(Object? v) => v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);

  DateTime? _date(Object? raw) {
    final text = raw is String ? raw : null;
    if (text == null || text.isEmpty) return null;
    return JsonValue.date(text);
  }

  @override
  Future<List<FormCheck>> load() async {
    final data = await _api.get('/api/v1/coach/form-checks');
    final rows = data is Map<String, dynamic>
        ? (data['items'] as List<dynamic>? ?? const <dynamic>[]).whereType<Map<String, dynamic>>()
        : const <Map<String, dynamic>>[];
    final items = [
      for (final row in rows)
        FormCheck(
          id: row['id'] as String,
          clientId: row['client_id'] as String? ?? '',
          clientName: row['client_name'] as String? ?? '',
          exercise: row['exercise'] as String?,
          videoUrl: row['video_url'] as String?,
          note: row['note'] as String?,
          status: row['status'] as String? ?? 'pending',
          reply: row['reply'] as String?,
          repliedAt: _date(row['replied_at']),
          createdAt: _date(row['created_at']),
          durationSeconds: _int(row['duration_seconds']),
          watchedAt: _date(row['watched_at']),
        ),
    ];
    // What needs an answer first, then the newest of each.
    items.sort((a, b) {
      if (a.isAnswered != b.isAnswered) return a.isAnswered ? 1 : -1;
      final left = a.createdAt, right = b.createdAt;
      if (left == null || right == null) return 0;
      return right.compareTo(left);
    });
    return items;
  }

  @override
  Future<void> markWatched(String id) async {
    await _api.patch('/api/v1/coach/form-checks/$id/watched');
  }

  @override
  Future<void> reply({required String id, required String body}) async {
    await _api.post('/api/v1/coach/form-checks/$id/reply', body: {'reply': body.trim()});
  }
}
