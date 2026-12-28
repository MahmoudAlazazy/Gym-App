import 'package:flutter/widgets.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/program_summary.dart';

/// The level and the kit in the reader's words.
String levelName(AppLocalizations l, String code) => switch (code) {
      'beginner' => l.programLevelBeginner,
      'intermediate' => l.programLevelIntermediate,
      'advanced' => l.programLevelAdvanced,
      _ => code,
    };

String kitName(AppLocalizations l, String code) => switch (code) {
      'gym' => l.programKitGym,
      'dumbbell' => l.programKitDumbbell,
      'none' => l.programKitNone,
      _ => code,
    };

/// "3 روتينات · متوسط · جيم", with the parts the catalogue does not state left
/// out rather than guessed.
String programFacts(BuildContext context, ProgramSummary p) {
  final l = AppLocalizations.of(context);
  return [
    l.programRoutines(p.routineCount),
    if (p.level != null && p.level!.isNotEmpty) levelName(l, p.level!),
    if (p.equipment != null && p.equipment!.isNotEmpty)
      kitName(l, p.equipment!),
  ].join(' · ');
}
