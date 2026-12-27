import '../../../../core/network/api_client.dart';
import '../../domain/content_page.dart';
import '../../domain/content_source.dart';

/// Content pages over the FIT CLUB API: the admin writes them, the app reads
/// them. An unpublished page is a 404 here, which the screen shows as its own
/// empty state rather than an invented page.
class ApiContentSource implements ContentSource {
  const ApiContentSource(this._api);

  final ApiClient _api;

  @override
  Future<ContentPage?> bySlug(String slug) async {
    final data = await _api.get('/api/v1/content/pages/$slug');
    final page = data is Map<String, dynamic> ? data['page'] : null;
    if (page is! Map<String, dynamic>) return null;
    return ContentPage(
      slug: page['slug'] as String? ?? slug,
      titleAr: page['title_ar'] as String? ?? '',
      titleEn: page['title_en'] as String? ?? '',
      bodyAr: page['body_ar'] as String? ?? '',
      bodyEn: page['body_en'] as String? ?? '',
      updatedAt: page['updated_at'] == null
          ? null
          : DateTime.tryParse(page['updated_at'] as String),
    );
  }
}
