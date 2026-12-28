import '../data/analysis_pipeline.dart';
import '../domain/analysis_report.dart';
import '../domain/pattern.dart';

/// The words the analysis uses, in the client's language.
///
/// These are report content, not screen chrome: a finding is a sentence about a
/// body, and it is written here rather than in the app's localization files so a
/// rule and its sentence sit in the same codebase and a new rule cannot ship
/// with a missing translation.
class FormCheckAnalysisText {
  const FormCheckAnalysisText({required this.arabic});

  final bool arabic;

  String pick(String ar, String en) => arabic ? ar : en;

  /// A finding's headline: what the rule saw, in three or four words.
  String issueTitle(String code) => pick(
        _issueTitlesAr[code] ?? 'ملاحظة على الحركة.',
        _issueTitlesEn[code] ?? 'A note on the movement.',
      );

  /// The measurement behind a finding, and the line it crossed.
  String issueDetail(FormIssue issue) {
    final measured = issue.measured;
    if (measured == null) return '';
    final unit = _unit(issue.unit);
    final value = _number(measured, issue.unit);
    final limit = issue.threshold == null ? null : _number(issue.threshold!, issue.unit);
    if (limit == null) {
      return pick('القياس: $value$unit.', 'Measured: $value$unit.');
    }
    return pick(
      'القياس: $value$unit. $limit$unit هو الحد.',
      'Measured: $value$unit. The line is $limit$unit.',
    );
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
        IssueSeverity.moderate => pick('متوسطة', 'Moderate'),
        IssueSeverity.major => pick('كبيرة', 'Major'),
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
      'carry_load_not_observed' => pick(
          'الوزن نفسه مش ظاهر للكاميرا، فالمقاس هنا الجسم والخطوة بس.',
          'The load itself is not visible to the camera, so only the body and the steps are measured.',
        ),
      'rotation_not_measured' => pick(
          'لف الجذع مش بيتقاس من كاميرا واحدة. المقاس هنا ميل الجسم والإيقاع.',
          'Torso rotation cannot be measured from one camera. The torso lean and tempo are what is measured.',
        ),
      'jump_impact_not_measured' => pick(
          'قوة الهبوط والارتطام مش مقاسة. المقاس هنا ثني الركبة والإيقاع.',
          'Landing force and impact are not measured. The knee bend and tempo are.',
        ),
      'general_pass' => pick(
          'التمرين ده مش من الحركات اللي القواعد مكتوبة لها، فالملاحظات هنا عامة: عدد التكرارات، مدى الحركة، والإيقاع.',
          'This exercise is not one of the movement patterns the rules were written for, so these notes are general: rep count, range of movement and tempo.',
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
        'triceps_locked_out' => pick('الكوع اتفرد لآخره في كل تكرار.', 'The elbow straightened fully every rep.'),
        'hinge_hinged_every_rep' => pick('الجسم اتني من الوسط في كل تكرار.', 'The hips hinged on every rep.'),
        'pulldown_full_range' => pick('مدى كامل من الفرد للسحب.', 'Full range from straight arm to the pull.'),
        'core_full_range' => pick('كل تكرار وصل لآخر المدى.', 'Every rep reached the end of the range.'),
        'core_controlled' => pick('الحركة كانت متحكم فيها، مش سريعة.', 'The movement was controlled, not rushed.'),
        'calf_full_range' => pick('كل تكرار طلع لآخر مدى الكعب.', 'Every rep reached the top of the heel range.'),
        'carry_tall' => pick('الجسم فضل مفرود وانت شايل.', 'The body stayed tall under the load.'),
        'rotation_controlled' => pick('الإيقاع ثابت.', 'The pace was steady.'),
        'hold_steady' => pick('الجسم فضل ثابت.', 'The body stayed still.'),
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
        'model_unavailable' => pick(
            'موديل ميديا بايب مش متاح في النسخة دي من التطبيق.',
            'The MediaPipe model is not available in this build.',
          ),
        'model_rejected_frame' => pick(
            'الموديل رفض فريم من المقطع.',
            'The model rejected a frame.',
          ),
        'decoder_failed' => pick('الجهاز مقدرش يفك المقطع.', 'The device could not decode the clip.'),
        'clip_unreadable' => pick(
            'الملف مش مقروء أو صيغته مش مدعومة.',
            'The file could not be read, or its format is not supported.',
          ),
        'no_frames' => pick('مفيش فريمات اتقريت من المقطع.', 'No frames were read from the clip.'),
        _ => pick('التحليل وقف.', 'The analysis stopped.'),
      };

  String stage(AnalysisStage stage) => switch (stage) {
        AnalysisStage.idle => pick('جاهز', 'Ready'),
        AnalysisStage.opening => pick('بيفتح المقطع', 'Opening the clip'),
        AnalysisStage.inferring => pick('بيقرأ الحركة', 'Reading the movement'),
        AnalysisStage.reporting => pick('بيجهّز التقرير', 'Building the report'),
        AnalysisStage.done => pick('خلص', 'Done'),
        AnalysisStage.failed => pick('وقف', 'Stopped'),
        AnalysisStage.cancelled => pick('اتلغى', 'Cancelled'),
      };

  /// The one-line name of what the rules read the movement as.
  String patternLabel(MovementPattern pattern) => pattern == MovementPattern.generic
      ? pick('حركة عامة', 'General movement')
      : PatternSpec.of(pattern).label(arabic);

  /// mm:ss for a timestamp in a message or on a chip.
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
  'triceps_incomplete_lockout': 'الكوع مش بيفرد لآخره',
  'triceps_short_range': 'مدى قصير من فوق',
  'triceps_body_swing': 'الجسم بيساعد بالمرجحة',
  'hinge_not_hinged': 'مفيش ثني من الوسط',
  'hinge_shallow': 'الحركة وقفت عالي',
  'hinge_knee_dominant': 'الركبة شغالة أكتر من الوسط',
  'hinge_torso_drift': 'الجسم بيفتح ويقفل',
  'pulldown_short_pull': 'السحب قصير',
  'pulldown_incomplete_extension': 'الذراع مش بيفرد لآخره',
  'pulldown_body_swing': 'الجسم بيتحرك مع السحب',
  'core_short_range': 'الحركة قصيرة',
  'core_rushed': 'الحركة سريعة',
  'calf_partial_range': 'مدى الكعب قصير',
  'calf_knee_bend': 'الركبة بتتني',
  'calf_bouncing': 'نط سريع من غير تحكم',
  'carry_leaning': 'ميل الجسم لقدام',
  'carry_squatting': 'الجسم بينزل وانت شايل',
  'rotation_torso_drift': 'الجسم بيتمايل',
  'jump_stiff_landing': 'هبوط من غير ثني كفاية',
  'jump_shallow': 'الحركة قصيرة',
  'hold_not_steady': 'الجسم مش ثابت',
  'hold_hips_sag': 'الحوض واقع',
  'hold_short': 'الثبات قصير',
  'general_short_range': 'مدى الحركة قصير',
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
  'triceps_incomplete_lockout': 'Elbow not straightening fully',
  'triceps_short_range': 'Short range at the top',
  'triceps_body_swing': 'Swinging the body',
  'hinge_not_hinged': 'No hinge at the hips',
  'hinge_shallow': 'The rep stopped high',
  'hinge_knee_dominant': 'Knees doing the work',
  'hinge_torso_drift': 'Torso rising and falling',
  'pulldown_short_pull': 'Short pull',
  'pulldown_incomplete_extension': 'Arm not opening fully',
  'pulldown_body_swing': 'Body moving with the pull',
  'core_short_range': 'Short range',
  'core_rushed': 'Rushed reps',
  'calf_partial_range': 'Heel range cut short',
  'calf_knee_bend': 'Knees bending',
  'calf_bouncing': 'Bouncing the reps',
  'carry_leaning': 'Leaning forward',
  'carry_squatting': 'Sinking under the load',
  'rotation_torso_drift': 'Torso drifting',
  'jump_stiff_landing': 'Stiff landing',
  'jump_shallow': 'Short movement',
  'hold_not_steady': 'Body not still',
  'hold_hips_sag': 'Hips sagging',
  'hold_short': 'Short hold',
  'general_short_range': 'Short range of movement',
};
