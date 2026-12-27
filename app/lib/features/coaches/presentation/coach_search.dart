import 'widgets/coach_card.dart';

/// The chip row above the coach list, and the search box behind it.
///
/// Both were private methods on the screen, so the only way to check that a
/// sentence-shaped specialty does not become a chip, or that a search for
/// "قوة" finds a card whose English label says strength, was to pump the whole
/// page. They are plain functions over the cards.

/// The distinct specialties worth a chip, in the order they first appear.
///
/// A chip is a category, not a paragraph: a coach whose specialty is a
/// sentence is found under All, and his sentence stays on his card.
List<String> scanSpecialties(List<CoachCardData> loaded) {
  final seen = <String>[];
  for (final card in loaded) {
    final value = card.role.trim();
    if (value.isEmpty) continue;
    final words = value.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    if (words > 3 || value.length > 26) continue;
    // The label is already in the page's language; capitalising it is only for
    // the Latin keys that came through unchanged.
    final label = value[0].toUpperCase() + value.substring(1);
    final key = label.toLowerCase();
    if (seen.any((s) => s.toLowerCase() == key)) continue;
    seen.add(label);
  }
  return seen;
}

/// True when the card answers the search box: by name, by the label the page
/// shows, or by the specialty exactly as the directory stores it, so a search
/// for "strength" still finds a card that reads «قوة».
bool coachMatchesQuery(CoachCardData card, String query) {
  if (query.trim().isEmpty) return true;
  final needle = query.trim().toLowerCase();
  return card.name.toLowerCase().contains(needle) ||
      card.role.toLowerCase().contains(needle) ||
      card.roleRaw.toLowerCase().contains(needle);
}
