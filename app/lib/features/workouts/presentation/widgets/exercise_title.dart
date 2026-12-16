/// The catalogue stores names lowercase ("barbell bench press"). Show them
/// title-cased at the UI edge; search always runs on the raw value.
String displayExerciseName(String raw) {
  const small = {
    'a',
    'an',
    'and',
    'of',
    'the',
    'with',
    'to',
    'on',
    'in',
    'for'
  };
  final words = raw.trim().split(RegExp(r'\s+'));
  final out = <String>[];
  for (var i = 0; i < words.length; i++) {
    final w = words[i];
    if (w.isEmpty) continue;
    final lower = w.toLowerCase();
    if (i > 0 && small.contains(lower)) {
      out.add(lower);
    } else {
      out.add(lower[0].toUpperCase() + lower.substring(1));
    }
  }
  return out.join(' ');
}
