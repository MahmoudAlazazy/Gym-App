import 'package:gym_app/l10n/generated/app_localizations.dart';

/// The catalogue stores body parts and equipment as English codes
/// ('upper legs', 'body weight'), which is right for the database and wrong for
/// an Arabic screen. This is the one place that turns a code into words, and it
/// falls back to the code itself so a new value shows up rather than vanishing.
String bodyPartName(AppLocalizations l, String code) => switch (code) {
      'back' => l.bpBack,
      'chest' => l.bpChest,
      'upper legs' => l.bpUpperLegs,
      'lower legs' => l.bpLowerLegs,
      'waist' => l.bpWaist,
      'arms' => l.bpArms,
      'upper arms' => l.bpUpperArms,
      'lower arms' => l.bpLowerArms,
      'cardio' => l.bpCardio,
      'shoulders' => l.bpShoulders,
      'core' => l.bpCore,
      'full body' => l.bpFullBody,
      'neck' => l.bpNeck,
      _ => code,
    };

String equipmentName(AppLocalizations l, String code) => switch (code) {
      'barbell' => l.eqBarbell,
      'dumbbell' => l.eqDumbbell,
      'body weight' => l.eqBodyWeight,
      'leverage machine' => l.eqLeverageMachine,
      'sled machine' => l.eqSledMachine,
      'cable' => l.eqCable,
      'machine' => l.eqMachine,
      'bands' => l.eqBands,
      'kettlebell' => l.eqKettlebell,
      'smith machine' => l.eqSmithMachine,
      'stability ball' => l.eqStabilityBall,
      'ez barbell' => l.eqEzBarbell,
      _ => code,
    };

/// The muscles a session names, as the catalogue spells them in English, in the
/// words an Arabic gym uses. The fallback is the English word itself, so a
/// muscle the map has not met shows up rather than vanishing.
String muscleName(AppLocalizations l, String code, {bool arabic = true}) =>
    !arabic
        ? code
        : switch (code.trim().toLowerCase()) {
            'pectorals' || 'chest' => 'الصدر',
            'lats' || 'latissimus dorsi' => 'الظهر العريض',
            'upper back' => 'أعلى الظهر',
            'traps' || 'trapezius' => 'الترابيس',
            'lower back' => 'أسفل الظهر',
            'spine' => 'العمود الفقري',
            'side delts' || 'delts' || 'deltoids' => 'الكتف',
            'rear delts' || 'posterior deltoids' => 'الكتف الخلفي',
            'front delts' || 'anterior deltoids' => 'الكتف الأمامي',
            'biceps' => 'البايسبس',
            'triceps' => 'الترايسبس',
            'forearms' || 'wrist flexors' || 'wrist extensors' => 'الساعد',
            'abs' || 'abdominals' || 'core' => 'البطن',
            'obliques' => 'الجانبية',
            'glutes' || 'gluteus maximus' => 'الأرداف',
            'quads' || 'quadriceps' => 'الفخذ الأمامي',
            'hamstrings' => 'الفخذ الخلفي',
            'calves' || 'gastrocnemius' || 'soleus' => 'السمانة',
            'hip flexors' => 'قابضات الورك',
            'adductors' => 'داخلي الفخذ',
            'abductors' => 'خارجي الفخذ',
            'neck' => 'الرقبة',
            'cardiovascular system' => 'القلب والرئة',
            _ => code,
          };
