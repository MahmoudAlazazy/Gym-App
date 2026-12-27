import 'dart:async';
import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';

import '../../features/auth/data/coach_repository.dart';
import '../../features/auth/domain/coach_profile.dart';
import '../../features/chat/data/chat_repository.dart';
import '../../features/chat/domain/chat_failure.dart';
import '../../features/chat/domain/chat_message.dart';
import '../../features/clients/data/clients_repository.dart';
import '../../features/clients/domain/client_answers.dart';
import '../../features/clients/domain/client_detail.dart';
import '../../features/clients/domain/coach_client.dart';
import '../../features/clients/domain/nutrition_targets.dart';
import '../../features/coach_onboarding/data/coach_application_repository.dart';
import '../../features/coach_onboarding/domain/entities/coach_application.dart';
import '../../features/meals/data/barcode_lookup.dart';
import '../../features/meals/data/meals_repository.dart';
import '../../features/meals/domain/coach_meal.dart';
import '../../features/programs/data/programs_repository.dart';
import '../../features/programs/domain/training_program.dart';
import '../../features/sessions/data/assignments_repository.dart';
import '../../features/sessions/data/sessions_repository.dart';
import '../../features/sessions/domain/booked_session.dart';
import '../../features/sessions/domain/coach_session.dart';

/// The app with no backend.
///
/// It holds sample rows so every screen can be built and reviewed, it accepts
/// writes and keeps them in memory for the session, and it never pretends a
/// write reached a database: screens that show it carry the DEMO badge. Nothing
/// in this file is read when a build asks for the demo wiring.
class DemoBackend
    implements
        CoachRepository,
        ClientsRepository,
        ProgramsRepository,
        SessionsRepository,
        AssignmentsRepository,
        MealsRepository,
        BarcodeLookup,
        CoachApplicationRepository,
        ChatRepository {
  DemoBackend({
    this.instant = false,
    DateTime? at,
    this.empty = false,
    this.failReads = false,
  }) : clock = at ?? DateTime.now() {
    if (!empty) _seed();
  }

  /// A coach with nothing yet: no clients, no programs, no sessions, no meals.
  /// It is how the empty screens are reviewed and tested.
  final bool empty;

  /// Every call throws, so the failure states are reviewed and tested too.
  final bool failReads;

  /// The moment the sample rows are built around. Fixed by the widget tests so
  /// a screen shot does not change every minute; the live clock otherwise.
  final DateTime clock;

  /// When true the demo backend answers with no delay, which is what the widget
  /// tests use so a screen can be rendered in one frame.
  final bool instant;

  static const _latency = Duration(milliseconds: 120);

  CoachProfile? _profile = const CoachProfile(
    id: 'demo-coach',
    fullName: 'أحمد شوقي',
    phone: '+20 100 000 0000',
    headline: 'مدرب قوة وتضخيم',
    bio: 'بدرّب على الأساسيات: سكوات، بنش، ديدليفت. برامج مبنية على أرقامك، ومتابعة أسبوعية.',
    specialty: 'قوة وتضخيم',
    city: 'القاهرة',
    yearsExperience: 6,
    rating: 4.9,
    clientsCount: 5,
  );

  final List<CoachClient> _clients = [];
  final List<TrainingProgram> _programs = [];
  final List<CoachSession> _sessions = [];
  final List<BookedSession> _bookings = [];
  final List<Assignment> _assignments = [];
  final List<CoachMeal> _meals = [];
  final Map<String, List<ChatMessage>> _threads = {};
  final List<CatalogueFood> _catalogue = const [
    CatalogueFood(
        fdcId: 321358, nameEn: 'Hummus, commercial', nameAr: 'حمص', kcal: 229,
        proteinG: 7.35, carbsG: 14.9, fatG: 17.1),
    CatalogueFood(
        fdcId: 171077, nameEn: 'Chicken, broilers or fryers, breast, meat only, cooked, roasted',
        nameAr: 'صدور فراخ مشوية', kcal: 165, proteinG: 31.0, carbsG: 0, fatG: 3.6),
    CatalogueFood(
        fdcId: 173944, nameEn: 'Rice, white, long-grain, regular, cooked', nameAr: 'أرز أبيض مسلوق',
        kcal: 130, proteinG: 2.69, carbsG: 28.2, fatG: 0.28),
    CatalogueFood(
        fdcId: 170148, nameEn: 'Oats, whole grain', nameAr: 'شوفان', kcal: 389,
        proteinG: 16.9, carbsG: 66.3, fatG: 6.9),
    CatalogueFood(
        fdcId: 171287, nameEn: 'Egg, whole, cooked, hard-boiled', nameAr: 'بيض مسلوق',
        kcal: 155, proteinG: 12.6, carbsG: 1.12, fatG: 10.6),
    CatalogueFood(
        fdcId: 175167, nameEn: 'Milk, whole, 3.25% milkfat', nameAr: 'لبن كامل الدسم',
        kcal: 61, proteinG: 3.15, carbsG: 4.8, fatG: 3.25),
    CatalogueFood(
        fdcId: 168155, nameEn: 'Bananas, raw', nameAr: 'موز', kcal: 89,
        proteinG: 1.09, carbsG: 22.8, fatG: 0.33),
    CatalogueFood(
        fdcId: 174608, nameEn: 'Peanut butter, smooth', nameAr: 'زبدة فول سوداني',
        kcal: 588, proteinG: 25.1, carbsG: 20.0, fatG: 50.4),
  ];

  /// One client's targets, keyed by client id: what he is on and any suggestion
  /// still waiting for the coach.
  final Map<String, List<CoachNutritionTarget>> _targets = {};

  void _seed() {
    final today = clock;

    // c1 has a suggestion the coach has not answered, c2 is on approved numbers,
    // so both states are on screen without touching anything.
    _targets['c1'] = [
      CoachNutritionTarget(
        id: 't1',
        energyKcal: 2450,
        proteinG: 150,
        carbG: 268,
        fatG: 68,
        source: 'suggested',
        effectiveFrom: today,
        createdAt: today.subtract(const Duration(hours: 20)),
        inputs: const TargetInputs(
          weightKg: 78,
          goal: 'build_muscle',
          daysPerWeek: 4,
          heightCm: 178,
          age: 24,
        ),
      ),
    ];
    _targets['c2'] = [
      CoachNutritionTarget(
        id: 't2',
        energyKcal: 1900,
        proteinG: 165,
        carbG: 150,
        fatG: 58,
        fibreG: 32,
        source: 'coach',
        effectiveFrom: today.subtract(const Duration(days: 6)),
        approvedAt: today.subtract(const Duration(days: 6)),
        createdAt: today.subtract(const Duration(days: 6)),
      ),
    ];

    _clients.addAll([
      CoachClient(
        id: 'c1',
        fullName: 'أحمد سيد',
        phone: '+20 101 111 1111',
        planName: 'برو',
        programTitle: 'تضخيم أ',
        programWeek: 2,
        programWeeks: 4,
        sessionsThisWeek: 3,
        lastTrainedOn: today.subtract(const Duration(days: 1)),
        joinedOn: DateTime(2026, 10, 3),
        answers: const ClientAnswers(
          goal: 'build_muscle',
          experience: 'intermediate',
          daysPerWeek: 4,
          environment: 'gym',
          weightKg: 78,
          heightCm: 178,
          age: 24,
          preferredTime: 'evening',
          completed: true,
        ),
        unreadMessages: 2,
        lastMessage: 'تمام يا كابتن، هنزل بكرة الصبح بدري',
        lastMessageAt: today.subtract(const Duration(minutes: 24)),
        nextSessionOn: today,
        nextSessionTitle: 'Push Day',
      ),
      CoachClient(
        id: 'c2',
        fullName: 'محمود عبد الله',
        phone: '+20 102 222 2222',
        planName: 'بيسك',
        programTitle: 'تنشيف 6 أسابيع',
        programWeek: 3,
        programWeeks: 6,
        sessionsThisWeek: 2,
        lastTrainedOn: today.subtract(const Duration(days: 2)),
        joinedOn: DateTime(2026, 11, 12),
        answers: const ClientAnswers(
          goal: 'lose_weight',
          experience: 'beginner',
          daysPerWeek: 3,
          environment: 'home',
          weightKg: 94,
          heightCm: 175,
          age: 31,
          injuries: 'ركبة شمال بتوجع في السكوات العميق',
          preferredTime: 'morning',
          completed: true,
        ),
        lastMessage: 'الوزن نزل 1.5 كيلو الأسبوع ده',
        lastMessageAt: today.subtract(const Duration(hours: 3)),
        nextSessionOn: today.add(const Duration(days: 1)),
        nextSessionTitle: 'جسم كامل',
      ),
      CoachClient(
        id: 'c3',
        fullName: 'عمر حسن',
        planName: 'برو',
        sessionsThisWeek: 0,
        joinedOn: today.subtract(const Duration(days: 4)),
        answers: const ClientAnswers(
          goal: 'general_fitness',
          experience: 'beginner',
          daysPerWeek: 2,
          environment: 'gym',
          weightKg: 70,
          heightCm: 172,
          completed: false,
        ),
        unreadMessages: 1,
        lastMessage: 'ممكن نبدأ أول أسبوع إزاي؟',
        lastMessageAt: today.subtract(const Duration(hours: 9)),
      ),
      CoachClient(
        id: 'c4',
        fullName: 'كريم فتحي',
        planName: 'بيسك',
        programTitle: 'مبتدئ جسم كامل',
        programWeek: 1,
        programWeeks: 4,
        sessionsThisWeek: 4,
        lastTrainedOn: today,
        joinedOn: DateTime(2026, 11, 28),
        answers: const ClientAnswers(
          goal: 'get_in_shape',
          experience: 'beginner',
          daysPerWeek: 4,
          environment: 'gym',
          weightKg: 66,
          heightCm: 170,
          age: 21,
          preferredTime: 'evening',
          completed: true,
        ),
        lastMessage: 'التمرين النهاردة كان جامد، شكراً يا كابتن',
        lastMessageAt: today.subtract(const Duration(days: 1, hours: 2)),
        nextSessionOn: today.add(const Duration(days: 1)),
        nextSessionTitle: 'Pull Day',
      ),
      CoachClient(
        id: 'c5',
        fullName: 'يوسف عادل',
        planName: 'برو',
        programTitle: 'قوة 5×5',
        programWeek: 4,
        programWeeks: 8,
        sessionsThisWeek: 3,
        lastTrainedOn: today.subtract(const Duration(days: 1)),
        joinedOn: DateTime(2026, 9, 20),
        answers: const ClientAnswers(
          goal: 'build_muscle',
          experience: 'advanced',
          daysPerWeek: 3,
          environment: 'gym',
          weightKg: 85,
          heightCm: 182,
          age: 27,
          preferredTime: 'evening',
          completed: true,
        ),
        nextSessionOn: today.add(const Duration(days: 2)),
        nextSessionTitle: 'Squat 5×5',
      ),
    ]);

    _sessions.addAll([
      const CoachSession(
        id: 's1',
        title: 'Push Day',
        description: 'صدر وكتف وتراي',
        durationMinutes: 65,
        exercises: [
          SessionExercise(
              name: 'Bench Press',
              sets: 4,
              reps: '8',
              restSeconds: 120,
              targetMuscle: 'chest',
              mediaPath: '/uploads/catalogue/bench-press.jpg'),
          SessionExercise(
              name: 'Incline Dumbbell Press',
              sets: 3,
              reps: '10',
              restSeconds: 90,
              mediaPath: '/uploads/catalogue/incline-press.jpg'),
          SessionExercise(name: 'Overhead Press', sets: 3, reps: '8', restSeconds: 90),
          SessionExercise(name: 'Cable Fly', sets: 3, reps: '12', restSeconds: 60),
          SessionExercise(name: 'Triceps Pushdown', sets: 3, reps: '12', restSeconds: 60),
        ],
        assignedThisWeek: 3,
      ),
      const CoachSession(
        id: 's2',
        title: 'Pull Day',
        description: 'ظهر وباي',
        durationMinutes: 60,
        exercises: [
          SessionExercise(name: 'Deadlift', sets: 4, reps: '5', restSeconds: 180),
          SessionExercise(name: 'Lat Pulldown', sets: 3, reps: '10', restSeconds: 90),
          SessionExercise(name: 'Barbell Row', sets: 3, reps: '8', restSeconds: 90),
          SessionExercise(name: 'Barbell Curl', sets: 3, reps: '12', restSeconds: 60),
        ],
        assignedThisWeek: 2,
      ),
      const CoachSession(
        id: 's3',
        title: 'Leg Day',
        description: 'أرجل وبطن',
        durationMinutes: 70,
        exercises: [
          SessionExercise(name: 'Squat', sets: 4, reps: '6', restSeconds: 150),
          SessionExercise(name: 'Romanian Deadlift', sets: 3, reps: '8', restSeconds: 120),
          SessionExercise(name: 'Leg Press', sets: 3, reps: '12', restSeconds: 90),
          SessionExercise(name: 'Calf Raise', sets: 4, reps: '15', restSeconds: 45),
        ],
        assignedThisWeek: 1,
      ),
      const CoachSession(
        id: 's4',
        title: 'جسم كامل',
        description: 'جلسة كاملة للمبتدئين',
        level: 'beginner',
        durationMinutes: 45,
        exercises: [
          SessionExercise(name: 'Goblet Squat', sets: 3, reps: '12', restSeconds: 60),
          SessionExercise(name: 'Push-up', sets: 3, reps: '10', restSeconds: 60),
          SessionExercise(name: 'Dumbbell Row', sets: 3, reps: '12', restSeconds: 60),
          SessionExercise(name: 'Plank', sets: 3, reps: '40 ثانية', restSeconds: 45),
        ],
        assignedThisWeek: 4,
      ),
    ]);

    _programs.addAll([
      TrainingProgram(
        id: 'p1',
        title: 'تضخيم أ',
        weeks: 4,
        goal: 'build_muscle',
        notes: 'زيادة وزن تدريجي 2.5 كيلو كل أسبوع على الأساسيات.',
        assignedClients: 1,
        days: _grid(weeks: 4, pattern: const {
          1: ('Push', 's1'),
          3: ('Pull', 's2'),
          5: ('Legs', 's3'),
        }),
      ),
      TrainingProgram(
        id: 'p2',
        title: 'تنشيف 6 أسابيع',
        weeks: 6,
        goal: 'lose_weight',
        assignedClients: 1,
        days: _grid(weeks: 6, pattern: const {
          1: ('جسم كامل', 's4'),
          3: ('جسم كامل', 's4'),
          6: ('كارديو', null),
        }),
      ),
      TrainingProgram(
        id: 'p3',
        title: 'قوة 5×5',
        weeks: 8,
        goal: 'build_muscle',
        assignedClients: 1,
        days: _grid(weeks: 8, pattern: const {
          1: ('Squat 5×5', 's3'),
          3: ('Push 5×5', 's1'),
          5: ('Pull 5×5', 's2'),
        }),
      ),
    ]);

    _assignments.addAll([
      Assignment(
        id: 'a1',
        clientId: 'c1',
        clientName: 'أحمد سيد',
        title: 'Push Day',
        scheduledFor: today,
        status: 'scheduled',
        programId: 'p1',
        programTitle: 'تضخيم أ',
        sent: true,
      ),
      Assignment(
        id: 'a2',
        clientId: 'c4',
        clientName: 'كريم فتحي',
        title: 'Pull Day',
        scheduledFor: today.add(const Duration(days: 1)),
        status: 'scheduled',
        programId: 'p2',
        programTitle: 'تنشيف 6 أسابيع',
        sent: true,
      ),
      Assignment(
        id: 'a3',
        clientId: 'c5',
        clientName: 'يوسف عادل',
        title: 'Squat 5×5',
        scheduledFor: today.add(const Duration(days: 2)),
        status: 'scheduled',
        programId: 'p3',
        programTitle: 'قوة 5×5',
        sent: true,
      ),
    ]);

    _meals.addAll(const [
      CoachMeal(id: 'm1', nameEn: 'Chicken and rice', nameAr: 'فراخ وأرز', kcal: 620, proteinG: 52, carbsG: 68, fatG: 12),
      CoachMeal(id: 'm2', nameEn: 'Oats with milk', nameAr: 'شوفان باللبن', kcal: 380, proteinG: 16, carbsG: 58, fatG: 9),
      CoachMeal(id: 'm3', nameEn: 'Tuna salad', nameAr: 'سلطة تونة', kcal: 290, proteinG: 34, carbsG: 9, fatG: 12),
      CoachMeal(id: 'm4', nameEn: 'Eggs and toast', nameAr: 'بيض وتوست', kcal: 340, proteinG: 21, carbsG: 28, fatG: 15),
      CoachMeal(id: 'm5', nameEn: 'Beef kofta', nameAr: 'كفتة لحمة', kcal: 470, proteinG: 38, carbsG: 12, fatG: 30),
      CoachMeal(id: 'm6', nameEn: 'Protein shake', nameAr: 'بروتين شيك', kcal: 210, proteinG: 30, carbsG: 8, fatG: 5),
      CoachMeal(id: 'm7', nameEn: 'Grilled fish', nameAr: 'سمك مشوي', kcal: 260, proteinG: 40, carbsG: 0, fatG: 10),
      CoachMeal(id: 'm8', nameEn: 'Rice pudding', nameAr: 'رز بلبن', kcal: 320, proteinG: 8, carbsG: 52, fatG: 9),
    ]);

    _threads['c1'] = [
      ChatMessage(
        id: 'x1',
        body: 'التمرين النهاردة إيه يا كابتن؟',
        sentAt: today.subtract(const Duration(hours: 5)),
        fromMe: false,
        readAt: today.subtract(const Duration(hours: 4, minutes: 40)),
      ),
      ChatMessage(
        id: 'x2',
        body: 'Push Day. البنش 4 سِت × 8 على نفس الوزن بتاع الأسبوع اللي فات.',
        sentAt: today.subtract(const Duration(hours: 4, minutes: 55)),
        fromMe: true,
        readAt: today.subtract(const Duration(hours: 4, minutes: 30)),
      ),
      ChatMessage(
        id: 'x3',
        body: 'تمام يا كابتن، هنزل بكرة الصبح بدري',
        sentAt: today.subtract(const Duration(minutes: 24)),
        fromMe: false,
      ),
    ];
    _threads['c2'] = [
      ChatMessage(
        id: 'y1',
        body: 'الوزن نزل 1.5 كيلو الأسبوع ده',
        sentAt: today.subtract(const Duration(hours: 3)),
        fromMe: false,
      ),
    ];
    _threads['c3'] = [
      ChatMessage(
        id: 'z1',
        body: 'ممكن نبدأ أول أسبوع إزاي؟',
        sentAt: today.subtract(const Duration(hours: 9)),
        fromMe: false,
      ),
    ];
    _threads['c4'] = [
      ChatMessage(
        id: 'w1',
        body: 'التمرين النهاردة كان جامد، شكراً يا كابتن',
        sentAt: today.subtract(const Duration(days: 1, hours: 2)),
        fromMe: false,
        readAt: today.subtract(const Duration(days: 1, hours: 1)),
      ),
    ];
  }

  static List<ProgramDay> _grid({
    required int weeks,
    required Map<int, (String, String?)> pattern,
  }) {
    return [
      for (var week = 1; week <= weeks; week++)
        for (final entry in pattern.entries)
          ProgramDay(
            weekIndex: week,
            dayOfWeek: entry.key,
            label: entry.value.$1,
            workoutId: entry.value.$2,
            workoutTitle: switch (entry.value.$2) {
              's1' => 'Push Day',
              's2' => 'Pull Day',
              's3' => 'Leg Day',
              's4' => 'جسم كامل',
              _ => null,
            },
          ),
    ];
  }

  Future<void> _wait() async {
    if (failReads) throw StateError('demo read failure');
    if (!instant) await Future<void>.delayed(_latency);
  }

  // ---------------------------------------------------------------- coach

  @override
  CoachProfile? get cachedProfile => _profile;

  CoachApplication? _application;

  @override
  bool get hasSession => true;

  @override
  Future<CoachApplication?> loadMine() async {
    await _wait();
    return _application;
  }

  @override
  Future<void> save(CoachApplication application) async {
    await _wait();
    _application = application;
  }

  @override
  Future<void> submit() async {
    await _wait();
    // Demo mode saves nothing: the badge on every screen says so.
    _application = null;
  }

  @override
  Future<String> uploadDocument({required List<int> bytes, required String extension}) async {
    await _wait();
    return 'demo/${DateTime.now().millisecondsSinceEpoch}.$extension';
  }

  @override
  Future<bool> createAccount({required String email, required String password}) async {
    await _wait();
    return true;
  }

  @override
  Future<bool> verifyEmailCode(
      {required String email, required String code}) async {
    await _wait();
    return code == '123456';
  }

  @override
  Future<void> resendVerificationCode(String email) async {
    await _wait();
  }

  @override
  Future<CoachProfile?> loadSignedIn() async {
    // The session read is not part of the failing-reads mode: that mode is for
    // proving what a screen does when its data does not come back, and the app
    // has to get past the gate to reach the screen at all.
    if (!instant) await Future<void>.delayed(_latency);
    return _profile;
  }

  @override
  Future<CoachProfile> signIn({required String email, required String password}) async {
    await _wait();
    if (email.trim().isEmpty || password.isEmpty) {
      throw StateError('empty credentials');
    }
    final profile = _profile ?? const CoachProfile(id: 'demo-coach');
    _profile = profile;
    return profile;
  }

  /// The address a code was last sent to, so the demo flow can answer the same
  /// way the server does without a mailbox.
  String? _resetEmail;

  @override
  Future<void> forgotPassword(String email) async {
    _resetEmail = email.trim();
  }

  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {
    await _wait();
    if (code != '123456' || email.trim() != _resetEmail) {
      throw StateError('invalid code');
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    if (code != '123456' || email.trim() != _resetEmail) {
      throw StateError('invalid code');
    }
  }

  @override
  Future<void> signOut() async {
    await _wait();
  }

  @override
  Future<CoachProfile> saveProfile({
    String? fullName,
    String? phone,
    String? headline,
    String? bio,
    String? specialty,
    String? city,
    int? yearsExperience,
  }) async {
    await _wait();
    final current = _profile ?? const CoachProfile(id: 'demo-coach');
    _profile = CoachProfile(
      id: current.id,
      fullName: fullName ?? current.fullName,
      phone: phone ?? current.phone,
      avatarUrl: current.avatarUrl,
      headline: headline ?? current.headline,
      bio: bio ?? current.bio,
      specialty: specialty ?? current.specialty,
      city: city ?? current.city,
      yearsExperience: yearsExperience ?? current.yearsExperience,
      rating: current.rating,
      clientsCount: current.clientsCount,
      application: current.application,
    );
    return _profile!;
  }

  @override
  Future<String> uploadAvatar({required Uint8List bytes, required String extension}) async {
    await _wait();
    return '';
  }

  // -------------------------------------------------------------- clients

  @override
  Future<List<CoachClient>> loadClients() async {
    await _wait();
    return List.unmodifiable(_clients);
  }

  @override
  Future<ClientDetail> loadDetail(String clientId) async {
    await _wait();
    final client = _clients.firstWhere(
      (c) => c.id == clientId,
      orElse: () => CoachClient(id: clientId),
    );
    final mine = _assignments.where((a) => a.clientId == clientId).toList();
    return ClientDetail(
      client: client,
      targets: ClientTargets.from(_targets[clientId] ?? const []),
      upcoming: mine.where((a) => !a.done).toList(),
      recentDone: mine.where((a) => a.done).toList(),
      recentMeals: [
        MealCheckIn(
          id: 'meal-1',
          mealType: 'lunch',
          takenAt: clock.subtract(const Duration(hours: 6)),
          note: 'فراخ وأرز، نفس اللي في المكتبة',
          calories: 620,
          libraryMealName: 'فراخ وأرز',
        ),
      ],
    );
  }

  // ------------------------------------------------------------- programs

  @override
  Future<List<TrainingProgram>> loadPrograms() async {
    await _wait();
    return List.unmodifiable(_programs);
  }

  @override
  Future<TrainingProgram> loadProgram(String id) async {
    await _wait();
    return _programs.firstWhere((p) => p.id == id);
  }

  @override
  Future<String> createProgram({
    required String title,
    required int weeks,
    String? goal,
    String? notes,
  }) async {
    await _wait();
    final id = 'p${_programs.length + 1}';
    _programs.insert(
      0,
      TrainingProgram(id: id, title: title, weeks: weeks, goal: goal, notes: notes),
    );
    return id;
  }

  @override
  Future<void> updateProgram({
    required String id,
    required String title,
    required int weeks,
    String? goal,
    String? notes,
  }) async {
    await _wait();
    final index = _programs.indexWhere((p) => p.id == id);
    if (index == -1) return;
    final current = _programs[index];
    _programs[index] = TrainingProgram(
      id: id,
      title: title,
      weeks: weeks,
      goal: goal,
      notes: notes,
      days: current.days.where((d) => d.weekIndex <= weeks).toList(),
      assignedClients: current.assignedClients,
      createdAt: current.createdAt,
    );
  }

  @override
  Future<void> saveDays(String programId, List<ProgramDay> days) async {
    await _wait();
    final index = _programs.indexWhere((p) => p.id == programId);
    if (index == -1) return;
    final current = _programs[index];
    _programs[index] = TrainingProgram(
      id: current.id,
      title: current.title,
      weeks: current.weeks,
      goal: current.goal,
      notes: current.notes,
      days: days,
      assignedClients: current.assignedClients,
      createdAt: current.createdAt,
    );
  }

  @override
  Future<void> deleteProgram(String id) async {
    await _wait();
    _programs.removeWhere((p) => p.id == id);
  }

  // ------------------------------------------------------------- sessions

  @override
  Future<List<CoachSession>> loadSessions() async {
    await _wait();
    return List.unmodifiable(_sessions);
  }

  @override
  Future<CoachSession> loadSession(String id) async {
    await _wait();
    return _sessions.firstWhere((s) => s.id == id);
  }

  @override
  Future<String> saveSession({
    String? id,
    required String title,
    String? description,
    required String level,
    int? durationMinutes,
    required List<SessionExercise> exercises,
  }) async {
    await _wait();
    final sessionId = id ?? 's${_sessions.length + 1}';
    final session = CoachSession(
      id: sessionId,
      title: title,
      description: description,
      level: level,
      durationMinutes: durationMinutes,
      exercises: exercises,
    );
    final index = _sessions.indexWhere((s) => s.id == sessionId);
    if (index == -1) {
      _sessions.insert(0, session);
    } else {
      _sessions[index] = session;
    }
    return sessionId;
  }

  @override
  Future<void> deleteSession(String id) async {
    await _wait();
    _sessions.removeWhere((s) => s.id == id);
  }

  @override
  Future<List<BookedSession>> bookedSessions() async {
    await _wait();
    final now = clock;
    final upcoming = _bookings.where((b) => b.startsAt.isAfter(now)).toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return List.unmodifiable(upcoming);
  }

  @override
  Future<BookedSession> scheduleSession({
    required String clientId,
    required DateTime startsAt,
    required DateTime endsAt,
    String? title,
    String? workoutId,
    String? location,
    String? notes,
  }) async {
    await _wait();
    CoachClient? client;
    for (final row in _clients) {
      if (row.id == clientId) client = row;
    }
    CoachSession? workout;
    for (final row in _sessions) {
      if (row.id == workoutId) workout = row;
    }
    final booking = BookedSession(
      id: 'b${_bookings.length + 1}',
      clientId: clientId,
      clientName: client?.fullName,
      title: title ?? workout?.title,
      workoutId: workoutId,
      location: location,
      notes: notes,
      startsAt: startsAt,
      endsAt: endsAt,
    );
    _bookings.add(booking);
    return booking;
  }

  // ---------------------------------------------------------- assignments

  @override
  Future<List<Assignment>> loadForDay(DateTime day) async {
    final all = await loadUpcoming(limit: 60);
    return all
        .where((a) =>
            a.scheduledFor.year == day.year &&
            a.scheduledFor.month == day.month &&
            a.scheduledFor.day == day.day)
        .toList();
  }

  @override
  Future<List<Assignment>> loadUpcoming({int limit = 20}) async {
    await _wait();
    final today = clock;
    final start = DateTime(today.year, today.month, today.day);
    final upcoming = _assignments.where((a) => !a.scheduledFor.isBefore(start)).toList()
      ..sort((a, b) => a.scheduledFor.compareTo(b.scheduledFor));
    return upcoming.take(limit).toList();
  }

  @override
  Future<void> assign({
    required String clientId,
    required String workoutId,
    DateTime? date,
    String? programId,
  }) async {
    await _wait();
    final session = _sessions.firstWhere((s) => s.id == workoutId);
    final client = _clients.firstWhere((c) => c.id == clientId);
    _assignments.add(Assignment(
      id: 'a${_assignments.length + 1}',
      clientId: clientId,
      clientName: client.name,
      title: session.title,
      scheduledFor: date ?? clock,
      status: 'scheduled',
      programId: programId,
      sent: true,
    ));
  }

  @override
  /// The demo keeps no photo on a check-in, so there is nothing to take off.
  @override
  Future<void> removeMealPhoto(String clientId, String mealId) async {
    await _wait();
  }

  @override
  Future<void> approveTargets(String clientId, TargetNumbers numbers) async {
    await _wait();
    final approved = CoachNutritionTarget(
      id: 't-$clientId-${clock.millisecondsSinceEpoch}',
      energyKcal: numbers.energyKcal,
      proteinG: numbers.proteinG,
      carbG: numbers.carbG,
      fatG: numbers.fatG,
      fibreG: numbers.fibreG,
      source: 'coach',
      effectiveFrom: clock,
      approvedAt: clock,
      createdAt: clock,
    );
    // The suggestion he just answered stops being a decision.
    _targets[clientId] = [
      approved,
      for (final row in _targets[clientId] ?? const <CoachNutritionTarget>[])
        if (!row.isApproved) row,
    ];
  }

  // ---------------------------------------------------------------- meals

  @override
  Future<List<CoachMeal>> loadMeals({String query = ''}) async {
    await _wait();
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return List.unmodifiable(_meals);
    return _meals
        .where((m) =>
            m.nameEn.toLowerCase().contains(trimmed) ||
            (m.nameAr ?? '').toLowerCase().contains(trimmed))
        .toList();
  }

  @override
  Future<List<CatalogueFood>> searchCatalogue(String query) async {
    await _wait();
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return _catalogue;
    return _catalogue
        .where((f) =>
            f.nameEn.toLowerCase().contains(trimmed) ||
            (f.nameAr ?? '').toLowerCase().contains(trimmed))
        .toList();
  }

  @override
  Future<String> saveMeal(CoachMealDraft draft) async {
    await _wait();
    final id = draft.id ?? 'm${_meals.length + 1}';
    final meal = CoachMeal(
      id: id,
      nameEn: draft.nameEn,
      nameAr: draft.nameAr,
      kcal: draft.kcal,
      proteinG: draft.proteinG,
      carbsG: draft.carbsG,
      fatG: draft.fatG,
      photoPath: draft.photoPath,
      barcode: draft.barcode,
      sourceFdcId: draft.sourceFdcId,
    );
    final index = _meals.indexWhere((m) => m.id == id);
    if (index == -1) {
      _meals.insert(0, meal);
    } else {
      _meals[index] = meal;
    }
    return id;
  }

  @override
  Future<void> deleteMeal(String id) async {
    await _wait();
    _meals.removeWhere((m) => m.id == id);
  }

  @override
  Future<String> uploadPhoto({required Uint8List bytes, required String extension}) async {
    await _wait();
    return '';
  }

  @override
  Future<String?> photoUrl(String path) async => null;

  // -------------------------------------------------------------- barcode

  @override
  Future<BarcodeProduct?> byBarcode(String barcode) async {
    await _wait();
    if (barcode.trim().isEmpty) return null;
    return const BarcodeProduct(
      barcode: '6221034100706',
      name: 'جبنة قريش',
      brand: 'بيتي',
      kcalPer100g: 98,
      proteinPer100g: 12,
      carbsPer100g: 3.4,
      fatPer100g: 4.3,
    );
  }

  // ----------------------------------------------------------------- chat

  @override
  Future<Either<ChatFailure, List<Conversation>>> loadConversations() => guardChat(() async {
    await _wait();
    return [
      for (final client in _clients)
        Conversation(
          clientId: client.id,
          name: client.name,
          avatarUrl: client.avatarUrl,
          lastBody: _threads[client.id]?.isNotEmpty == true
              ? _threads[client.id]!.last.body
              : null,
          lastAt: _threads[client.id]?.isNotEmpty == true
              ? _threads[client.id]!.last.sentAt
              : null,
          unread: client.unreadMessages,
          mineLast: _threads[client.id]?.isNotEmpty == true
              ? _threads[client.id]!.last.fromMe
              : false,
        ),
    ];
  });

  @override
  Future<Either<ChatFailure, List<ChatMessage>>> loadThread(String clientId,
          {DateTime? before, int limit = 100}) =>
      guardChat(() async {
        await _wait();
        return List.unmodifiable(_threads[clientId] ?? const <ChatMessage>[]);
      });

  /// Demo mode has no socket to listen to, so the stream hands back the thread
  /// once and ends. The screen then says it is not live, which is the truth.
  @override
  Stream<List<ChatMessage>> watchThread(String clientId) async* {
    final thread = await loadThread(clientId);
    yield thread.getOrElse((_) => const <ChatMessage>[]);
  }

  @override
  Future<Either<ChatFailure, Unit>> send({
    required String clientId,
    required String body,
    String? attachmentUrl,
    String? attachmentType,
    int? attachmentDurationSeconds,
  }) =>
      guardChat(() async {
    await _wait();
    _threads.putIfAbsent(clientId, () => []).add(ChatMessage(
          id: 'demo-${clock.microsecondsSinceEpoch}',
          body: body,
          sentAt: clock,
          fromMe: true,
          attachmentUrl: attachmentUrl,
          attachmentType: attachmentType,
          durationSeconds: attachmentDurationSeconds,
        ));
    return unit;
  });

  @override
  Future<Either<ChatFailure, String>> uploadVoice(
          {required List<int> bytes, required String extension}) =>
      guardChat(() async {
        await _wait();
        throw StateError('Voice notes need the API; this build has no server.');
      });

  /// The demo backend stores nothing, so a picked picture has nowhere to live.
  @override
  Future<Either<ChatFailure, String>> uploadChatPhoto(
          {required List<int> bytes, required String extension}) =>
      guardChat(() async {
        await _wait();
        throw StateError('Photos need the API; this build has no server.');
      });

  @override
  Future<Either<ChatFailure, Unit>> deleteMessage(String clientId, String messageId,
          {required bool forEveryone}) =>
      guardChat(() async {
        await _wait();
        _threads[clientId]?.removeWhere((m) => m.id == messageId);
        return unit;
      });

  @override
  Future<Either<ChatFailure, Unit>> markRead(String clientId) => guardChat(() async {
    final thread = _threads[clientId];
    if (thread == null) return unit;
    _threads[clientId] = [
      for (final message in thread)
        message.fromMe
            ? message
            : ChatMessage(
                id: message.id,
                body: message.body,
                sentAt: message.sentAt,
                fromMe: false,
                readAt: message.readAt ?? clock,
              ),
    ];
    return unit;
  });
}
