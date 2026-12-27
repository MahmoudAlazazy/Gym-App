/// The muscle a session trains, in the words the screen shows.
///
/// The catalogue stores one slug per exercise (`pectorals`, `side delts`), so the
/// card names the muscles from those slugs rather than from a copy of the plan.
/// A slug nobody here knows is shown as it came, which is honest and better than
/// dropping a muscle out of the list.
const Map<String, (String en, String ar)> _muscles = {
  'chest': ('Chest', 'الصدر'),
  'pectorals': ('Chest', 'الصدر'),
  'back': ('Back', 'الظهر'),
  'lats': ('Lats', 'الظهر العريض'),
  'upper back': ('Upper back', 'أعلى الظهر'),
  'traps': ('Traps', 'الترابيس'),
  'trapezius': ('Traps', 'الترابيس'),
  'lower back': ('Lower back', 'أسفل الظهر'),
  'shoulders': ('Shoulders', 'أكتاف'),
  'shoulder': ('Shoulder', 'الكتف'),
  'delts': ('Delts', 'الكتف'),
  'deltoids': ('Deltoids', 'الكتف'),
  'front delts': ('Front delts', 'الكتف الأمامي'),
  'side delts': ('Side delts', 'الكتف الجانبي'),
  'rear delts': ('Rear delts', 'الكتف الخلفي'),
  'arms': ('Arms', 'الدراع'),
  'biceps': ('Biceps', 'البايسبس'),
  'triceps': ('Triceps', 'الترايسبس'),
  'forearms': ('Forearms', 'الساعد'),
  'abs': ('Abs', 'البطن'),
  'core': ('Core', 'الوسط'),
  'obliques': ('Obliques', 'الجانب'),
  'glutes': ('Glutes', 'المؤخرة'),
  'legs': ('Legs', 'الرجل'),
  'quads': ('Quads', 'الفخذ الأمامي'),
  'quadriceps': ('Quads', 'الفخذ الأمامي'),
  'abdominals': ('Abs', 'البطن'),
  'gluteus maximus': ('Glutes', 'المؤخرة'),
  'deltoid': ('Delts', 'الكتف'),
  'hamstrings': ('Hamstrings', 'الفخذ الخلفي'),
  'adductors': ('Adductors', 'الفخذ الداخلي'),
  'abductors': ('Abductors', 'الفخذ الخارجي'),
  'calves': ('Calves', 'السمانة'),
  'full body': ('Full body', 'الجسم كله'),
  'cardio': ('Cardio', 'الكارديو'),
};

/// The muscle's name in the language on screen.
String muscleName(String slug, {required bool arabic}) {
  final key = slug.trim().toLowerCase();
  final pair = _muscles[key];
  if (pair == null) return slug.trim();
  return arabic ? pair.$2 : pair.$1;
}
