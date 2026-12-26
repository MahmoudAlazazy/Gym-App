import 'package:fit_club_coach/features/coach_ai_analysis/domain/analysis_report.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/presentation/analysis_text.dart';
import 'package:flutter_test/flutter_test.dart';

/// The audit read this file's Arabic literals as untranslated text. They are not:
/// every sentence is a pair and the language is chosen by the app's locale. This
/// test is the guard that keeps it that way - an English build must never show an
/// Arabic sentence, and an Arabic build must never fall back to the English one.
void main() {
  final arabic = RegExp('[\u0600-\u06FF]');

  const codes = <String>[
    'squat_shallow_depth',
    'squat_forward_lean',
    'squat_heel_lift',
    'tempo_fast_eccentric',
    'curl_incomplete_top',
    'curl_partial_bottom',
    'curl_body_swing',
    'pushup_shallow_depth',
    'pushup_hips_sag',
    'press_incomplete_lockout',
    'press_short_range',
    'lateral_raise_below_shoulder',
    'lunge_shallow',
    'row_not_hinged',
    'row_short_pull',
    'bench_incomplete_lockout',
    'bench_bar_path',
    'knee_tracking_in',
    'heel_lift_bottom',
    'depth_above_parallel',
    'elbow_flare',
    'wrist_break',
    'neck_forward',
    'tempo_fast_concentric',
    'range_partial',
  ];

  test('an English build never shows an Arabic sentence', () {
    const text = AnalysisText(arabic: false);
    for (final code in codes) {
      final title = text.issueTitle(code);
      expect(arabic.hasMatch(title), isFalse, reason: 'title for $code');
      // A code with no sentence falls back to the generic one; that is a gap in
      // the table, not a translation, and it must not be the Arabic fallback.
      expect(title, isNot(contains('ملاحظة')));
    }
  });

  test('an Arabic build answers in Arabic for the same codes', () {
    const text = AnalysisText(arabic: true);
    for (final code in codes) {
      expect(arabic.hasMatch(text.issueTitle(code)), isTrue, reason: 'title for $code');
    }
  });

  test('a limitation reads in the build language, both ways', () {
    const limitation = Limitation(code: 'clip_too_short', detail: '12');

    expect(arabic.hasMatch(const AnalysisText(arabic: false).limitation(limitation)), isFalse);
    expect(arabic.hasMatch(const AnalysisText(arabic: true).limitation(limitation)), isTrue);
  });

  test('a failure reason reads in the build language, both ways', () {
    expect(arabic.hasMatch(const AnalysisText(arabic: false).failure('download_failed')), isFalse);
    expect(arabic.hasMatch(const AnalysisText(arabic: true).failure('download_failed')), isTrue);
  });
}
