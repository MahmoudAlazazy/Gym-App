import '../data/analysis_pipeline.dart';
import '../domain/analysis_report.dart';
import '../domain/exercise_spec.dart';
import 'analysis_controller.dart';

/// The words the analysis uses, in the coach's language.
///
/// These are report content, not screen chrome: a finding is a sentence about a
/// body, and the coach rewrites it before it is sent. They live here rather than
/// in the app's localization files so a rule and its sentence sit in the same
/// codebase and a new rule cannot ship with a missing translation.
class AnalysisText implements AnalysisTextBuilder {
  const AnalysisText({required this.arabic});

  final bool arabic;

  String pick(String ar, String en) => arabic ? ar : en;

  /// A finding's headline: what the rule saw, in three or four words.
  String issueTitle(String code) => pick(
        _issueTitlesAr[code] ?? 'ملاحظة على الحركة.',
        _issueTitlesEn[code] ?? 'A note on the movement.',
      );

  /// The measurement behind a finding, and the line it crossed.
  ///
  /// One template for every rule, because inventing a sentence per rule invites
  /// sentences that say more than the number does.
  String issueDetail(FormIssue issue) {
    final measured = issue.measured;
    if (measured == null) return '';
    final unit = _unit(issue.unit);
    final value = _number(measured, issue.unit);
    final limit = issue.threshold == null ? null : _number(issue.threshold!, issue.unit);
    if (limit == null) {
      return pick('القياس: $value$unit.', 'Measured: $value$unit.');
    }
    final direction = _direction(issue);
    return pick(
      'القياس: $value$unit. $direction $limit$unit.',
      'Measured: $value$unit. $direction $limit$unit.',
    );
  }

  String _direction(FormIssue issue) {
    // Which way the rule reads depends on the measurement, so the sentence is
    // chosen by the code's own family rather than by the numbers.
    const lowerIsWorse = <String>{
      'squat_shallow_depth',
      'pushup_shallow_depth',
      'lunge_shallow',
      'curl_partial_bottom',
      'press_incomplete_lockout',
      'bench_incomplete_lockout',
      'lateral_raise_below_shoulder',
      'row_not_hinged',
      'row_short_pull',
      'curl_incomplete_top',
      'lateral_raise_elbow_bend',
      'press_short_range',
      'bench_shallow_depth',
    };
    const higherIsWorse = <String>{
      'squat_forward_lean',
      'squat_heel_lift',
      'pushup_hips_sag',
      'press_torso_arch',
      'curl_body_swing',
      'lateral_raise_body_swing',
      'lateral_raise_above_shoulder',
      'row_torso_drift',
      'row_torso_too_high',
      'lunge_forward_lean',
      'lunge_very_deep',
    };
    if (lowerIsWorse.contains(issue.code)) {
      return pick('المفروض أقل من أو يساوي', 'the rule expects at most');
    }
    if (higherIsWorse.contains(issue.code)) {
      return pick('المفروض أقل من', 'the rule expects under');
    }
    if (issue.code == 'tempo_fast_eccentric') {
      return pick('المفروض أطول من', 'the rule expects longer than');
    }
    return pick('الحد:', 'threshold:');
  }

  String _number(double value, String? unit) {
    if (unit == 's') return value.toStringAsFixed(1);
    if (unit == 'ratio') return (value * 100).toStringAsFixed(0);
    return value.round().toString();
  }

  String _unit(String? unit) => switch (unit) {
        'deg' => '°',
        's' => pick(' ث', 's'),
        'ratio' => '%',
        _ => '',
      };

  String severity(IssueSeverity severity) => switch (severity) {
        IssueSeverity.note => pick('ملاحظة', 'Note'),
        IssueSeverity.moderate => pick('يستاهل تصحيح', 'Worth correcting'),
        IssueSeverity.major => pick('مهم', 'Important'),
      };

  /// Why a check could not be run, or what the clip could not show.
  String limitation(Limitation limitation) {
    final detail = limitation.detail;
    return switch (limitation.code) {
      'pose_rarely_visible' => pick(
          'الموديل لقى الجسم في $detail% بس من الفريمات، فمفيش تحليل ممكن.',
          'The model found a body in only $detail% of the frames, so there is nothing to analyse.',
        ),
      'clip_too_short' => pick(
          'المقطع قصير جدًا ($detail فريم فيه جسم).',
          'The clip is too short ($detail frames held a body).',
        ),
      'body_partly_out_of_frame' => pick(
          'أجزاء من الجسم خارج الكادر أو متغطية. متوسط الوضوح $detail%.',
          'Parts of the body were out of frame or hidden. Mean visibility $detail%.',
        ),
      'joint_never_visible' => pick(
          'المفصل اللي الحركة بتتقاس منه مش ظاهر في المقطع.',
          'The joint the movement is measured from was never visible.',
        ),
      'no_repetition_detected' => pick(
          'مفيش تكرار كامل اتحرك فيه المفصل $detail° على الأقل.',
          'No full repetition moved the joint by at least $detail°.',
        ),
      'camera_angle_mismatch' => pick(
          'الكاميرا مش الزاوية اللي القواعد دي مكتوبة لها (المطلوب: $detail). التحليل شغال، بس بعض الفحوصات مش هتشتغل.',
          'The camera is not the angle these rules were written for (expected: $detail). The analysis ran, but some checks do not apply.',
        ),
      'knee_alignment_needs_front_view' => pick(
          'ميل الركبة للداخل أو للخارج محتاج تصوير من قدام. مش مقاس هنا.',
          'Knee tracking in or out needs a front view. Not measured here.',
        ),
      'lunge_knee_tracking_needs_front_view' => pick(
          'مسار الركبة الأمامية محتاج تصوير من قدام. مش مقاس هنا.',
          'Front-knee tracking needs a front view. Not measured here.',
        ),
      'bench_bar_not_observed' => pick(
          'البار مش ظاهر للموديل، فالبرنامج مبيقيسش مساره ولا القبضة. المقاس هنا مدى الكوع والإيقاع بس.',
          'The bar is not visible to the model, so its path and the grip are not measured. Only elbow range and tempo are.',
        ),
      'analysis_failed' => failure(detail),
      _ => pick('الفحص ده مش متاح للمقطع ده.', 'This check is not available for this clip.'),
    };
  }

  String positive(String code) => switch (code) {
        'squat_depth_reached' => pick('النزلة وصلت للعمق المطلوب.', 'Depth reached on the reps.'),
        'tempo_consistent' => pick('إيقاع التكرارات ثابت.', 'The reps were evenly paced.'),
        'curl_full_flexion' => pick('الكوع اتقفل بالكامل في كل تكرار.', 'The elbow reached full flexion every rep.'),
        'pushup_body_line_held' => pick('الجسم فضل في خط واحد.', 'The body held its line.'),
        'lateral_raise_height_reached' => pick('الذراعين وصلوا لمستوى الكتف.', 'The arms reached shoulder height.'),
        // A rule this build does not know is still a good point, not a code.
        _ => pick('نقطة اتظبطت في الأداء.', 'A point done well.'),
      };

  String improvement(String code) => switch (code) {
        'squat_check_front_view' => pick(
            'صوّر من قدام مرة كمان لمتابعة الركبة.',
            'Film a front view next time to check the knees.',
          ),
        _ => code,
      };

  String failure(String? reason) => switch (reason) {
        'download_failed' => pick('المقطع منتزلش. جرّب تاني.', 'The clip did not download. Try again.'),
        'model_unavailable' => pick(
            'موديل ميديا بايب مش متاح في النسخة دي من التطبيق.',
            'The MediaPipe model is not available in this build.',
          ),
        'model_rejected_frame' => pick(
            'الموديل رفض فريم من المقطع.',
            'The model rejected a frame.',
          ),
        'decoder_failed' => pick('الجهاز مقدرش يفك المقطع.', 'The device could not decode the clip.'),
        'clip_unreadable' => pick('الملف مش مقروء أو صيغته مش مدعومة.', 'The file could not be read, or its format is not supported.'),
        'no_frames' => pick('مفيش فريمات اتقريت من المقطع.', 'No frames were read from the clip.'),
        _ => pick('التحليل وقف.', 'The analysis stopped.'),
      };

  String stage(AnalysisStage stage) => switch (stage) {
        AnalysisStage.idle => pick('جاهز', 'Ready'),
        AnalysisStage.downloading => pick('بينزّل المقطع', 'Downloading the clip'),
        AnalysisStage.opening => pick('بيفتح المقطع', 'Opening the clip'),
        AnalysisStage.inferring => pick('بيقرأ الحركة', 'Reading the movement'),
        AnalysisStage.reporting => pick('بيجهّز التقرير', 'Building the report'),
        AnalysisStage.done => pick('خلص', 'Done'),
        AnalysisStage.failed => pick('وقف', 'Stopped'),
        AnalysisStage.cancelled => pick('اتلغى', 'Cancelled'),
      };

  /// The sentence a coach's message uses for one finding.
  @override
  String findingLine(FormIssue issue) {
    final detail = issueDetail(issue);
    return detail.isEmpty ? issueTitle(issue.code) : '${issueTitle(issue.code)} — $detail';
  }

  String exerciseLabel(ExerciseSpec spec) => spec.label(arabic);

  String viewLabel(String view) => switch (view) {
        'front' => pick('من قدام', 'front'),
        'side' => pick('من الجنب', 'side'),
        _ => pick('مايل', 'oblique'),
      };

  /// mm:ss for a timestamp in a message or on a chip.
  @override
  String stamp(int timestampMs) {
    final total = (timestampMs / 1000).round();
    final minutes = total ~/ 60;
    final seconds = total % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}

const Map<String, String> _issueTitlesAr = <String, String>{
  'squat_shallow_depth': 'النزلة مش كاملة',
  'squat_forward_lean': 'ميل الجسم لقدام زيادة',
  'squat_heel_lift': 'الكعب بيتشال',
  'tempo_fast_eccentric': 'نزول سريع',
  'curl_incomplete_top': 'الكوع مش بيتقفل لآخره',
  'curl_partial_bottom': 'الذراع مش بيفرد لآخره',
  'curl_body_swing': 'الجسم بيساعد بالمرجحة',
  'pushup_shallow_depth': 'الضغط مش واصل لتحت',
  'pushup_hips_sag': 'الحوض واقع أو مايل',
  'press_incomplete_lockout': 'الكوع مش بيفرد لآخره فوق',
  'press_short_range': 'مدى قصير من تحت',
  'press_torso_arch': 'تقويس الضهر',
  'lateral_raise_below_shoulder': 'الذراع مش واصل لمستوى الكتف',
  'lateral_raise_above_shoulder': 'الذراع أعلى من الكتف',
  'lateral_raise_elbow_bend': 'الكوع مقفول زيادة',
  'lateral_raise_body_swing': 'الجسم بيتحرك مع الرفع',
  'lunge_shallow': 'الطعن مش واصل لتحت',
  'lunge_very_deep': 'الطعن أعمق من اللازم',
  'lunge_forward_lean': 'ميل الجسم لقدام',
  'row_not_hinged': 'الجسم مش منحني كفاية',
  'row_torso_too_high': 'الجسم عالي زيادة',
  'row_torso_drift': 'الجسم بيفتح ويقفل',
  'row_short_pull': 'السحب قصير',
  'bench_incomplete_lockout': 'مش بيفرد لآخره',
  'bench_shallow_depth': 'البار مش واصل للصدر',
};

const Map<String, String> _issueTitlesEn = <String, String>{
  'squat_shallow_depth': 'Depth cut short',
  'squat_forward_lean': 'Leaning too far forward',
  'squat_heel_lift': 'Heel coming up',
  'tempo_fast_eccentric': 'Fast lowering',
  'curl_incomplete_top': 'Elbow not closing fully',
  'curl_partial_bottom': 'Arm not opening fully',
  'curl_body_swing': 'Swinging the body',
  'pushup_shallow_depth': 'Not going low enough',
  'pushup_hips_sag': 'Hips sagging or piking',
  'press_incomplete_lockout': 'Not locking out overhead',
  'press_short_range': 'Short range at the bottom',
  'press_torso_arch': 'Arching the back',
  'lateral_raise_below_shoulder': 'Arms short of shoulder height',
  'lateral_raise_above_shoulder': 'Arms past shoulder height',
  'lateral_raise_elbow_bend': 'Elbows bent too much',
  'lateral_raise_body_swing': 'Body moving with the raise',
  'lunge_shallow': 'Lunge not deep enough',
  'lunge_very_deep': 'Lunge deeper than needed',
  'lunge_forward_lean': 'Leaning forward',
  'row_not_hinged': 'Not hinged enough',
  'row_torso_too_high': 'Torso too upright',
  'row_torso_drift': 'Torso rising and falling',
  'row_short_pull': 'Short pull',
  'bench_incomplete_lockout': 'Not locking out',
  'bench_shallow_depth': 'Bar short of the chest',
};
