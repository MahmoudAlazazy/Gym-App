import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/features/form_check/analysis/domain/pattern.dart';
import 'package:gym_app/features/form_check/analysis/domain/pattern_catalogue.dart';

/// The catalogue this app analyses, as it is shipped: every named exercise, with
/// the body part, equipment, trained muscle and category the catalogue stores.
///
/// The count below is the number of exercises the coverage number is reported
/// against, so it is read from the catalogue itself rather than estimated.
List<ExerciseRef> catalogue() {
  final file = File('test/fixtures/exercise_catalogue.tsv');
  if (!file.existsSync()) {
    throw StateError('catalogue fixture is missing: ${file.path}');
  }
  final rows = <ExerciseRef>[];
  for (final line in file.readAsLinesSync()) {
    if (line.trim().isEmpty) continue;
    final cells = line.split('\t');
    rows.add(ExerciseRef(
      id: cells[0],
      name: cells[1],
      bodyPart: cells[2],
      equipment: cells[3],
      target: cells[4],
      category: cells[5],
    ));
  }
  return rows;
}

void main() {
  group('pattern coverage over the catalogue', () {
    late final List<ExerciseRef> rows;
    setUpAll(() => rows = catalogue());

    test('the catalogue is the whole catalogue', () {
      expect(rows.length, 5631);
    });

    test('every exercise is placed, and none throws', () {
      for (final row in rows) {
        final match = PatternCatalogue.classify(row);
        expect(match.pattern, isNotNull, reason: row.name);
        expect(match.spec.id, isNotEmpty, reason: row.name);
      }
    });

    test('most of the catalogue maps to a specific pattern', () {
      final counts = <MovementPattern, int>{};
      for (final row in rows) {
        final pattern = PatternCatalogue.classify(row).pattern;
        counts[pattern] = (counts[pattern] ?? 0) + 1;
      }
      final generic = counts[MovementPattern.generic] ?? 0;
      final specific = rows.length - generic;
      // ignore: avoid_print
      print('COVERAGE total=${rows.length} specific=$specific '
          'generic=$generic '
          '${(100 * specific / rows.length).toStringAsFixed(1)}%');
      for (final entry in (counts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value)))) {
        // ignore: avoid_print
        print('COVERAGE ${entry.key.name}=${entry.value}');
      }
      expect(specific / rows.length, greaterThan(0.75));
    });

    test('the general pass is the residue, not a catch-all for named movements', () {
      // Anything the general pass catches has to be a stretch, a drill, a
      // position or a machine movement: never a plain named lift.
      final named = <String>{
        'barbell bench press',
        'barbell deadlift',
        'barbell full squat',
        'barbell bent over row',
        'barbell curl',
        'cable pulldown',
        'dumbbell lateral raise',
        'barbell shoulder press',
        'barbell lunge',
        'weighted crunch',
        'standing calf raise',
        'farmer walk',
      };
      for (final name in named) {
        final pattern = PatternCatalogue.patternForName(name);
        expect(pattern, isNot(MovementPattern.generic), reason: name);
      }
    });

    test('a leg curl is a knee movement, not an elbow one', () {
      expect(PatternCatalogue.patternForName('lever lying leg curl'),
          MovementPattern.hinge);
      expect(PatternCatalogue.patternForName('barbell curl'),
          MovementPattern.curl);
    });

    test('a calf raise is an ankle movement, not a shoulder one', () {
      expect(PatternCatalogue.patternForName('standing calf raise'),
          MovementPattern.calf);
      expect(PatternCatalogue.patternForName('dumbbell lateral raise'),
          MovementPattern.raise);
    });

    test('a plank is a hold, not a rep', () {
      expect(PatternCatalogue.patternForName('front plank'), MovementPattern.hold);
    });
  });
}
