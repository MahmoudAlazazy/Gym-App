/// A page an admin writes, in both languages. The app shows the reader's own
/// language and nothing of its own: no title, no paragraph, no filler.
class ContentPage {
  const ContentPage({
    required this.slug,
    required this.titleAr,
    required this.titleEn,
    required this.bodyAr,
    required this.bodyEn,
    this.updatedAt,
  });

  final String slug;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final DateTime? updatedAt;

  String title(bool arabic) => arabic ? titleAr : titleEn;
  String body(bool arabic) => arabic ? bodyAr : bodyEn;
}
