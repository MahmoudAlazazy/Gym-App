import 'content_page.dart';

/// Where a content page comes from. The screen depends on this, not on the
/// HTTP implementation, so the data layer stays behind an abstraction.
abstract class ContentSource {
  Future<ContentPage?> bySlug(String slug);
}
