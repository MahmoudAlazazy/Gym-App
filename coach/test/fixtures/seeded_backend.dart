import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/features/chat/domain/chat_failure.dart';
import 'package:fit_club_coach/features/chat/domain/chat_message.dart';
import 'package:fit_club_coach/features/clients/domain/client_answers.dart';
import 'package:fit_club_coach/features/clients/domain/client_detail.dart';
import 'package:fit_club_coach/features/clients/domain/coach_client.dart';
import 'package:fit_club_coach/features/meals/domain/coach_meal.dart';
import 'package:fit_club_coach/features/programs/domain/training_program.dart';
import 'package:fit_club_coach/features/sessions/domain/coach_session.dart';
import 'package:fpdart/fpdart.dart';

/// Known rows, written out here rather than taken from the demo backend's own
/// list, so a screen is proven to render what it is handed.
///
/// Not the demo data: 3 clients (one on a 6-week program in week 3, one with no
/// program, one with nothing filled in), 2 sessions today, 3 meals with macros,
/// a thread of 9 messages with the coach's three already read.
final DateTime seedNow = DateTime(2026, 12, 14, 18, 30);

final List<CoachClient> seedClients = [
  CoachClient(
    id: 'client-a',
    fullName: 'نور الشربيني',
    planName: 'برو',
    programTitle: 'قوة 6 أسابيع',
    programWeek: 3,
    programWeeks: 6,
    sessionsThisWeek: 3,
    joinedOn: DateTime(2026, 11, 2),
    unreadMessages: 2,
    nextSessionOn: DateTime(2026, 12, 14, 19, 0),
    nextSessionTitle: 'سفلي أ',
    answers: const ClientAnswers(
      goal: 'build_muscle',
      experience: 'intermediate',
      daysPerWeek: 3,
      environment: 'gym',
      weightKg: 63,
      heightCm: 168,
      age: 26,
      injuries: 'كتف يمين حساس في الضغط فوق الراس',
      preferredTime: 'evening',
      completed: true,
    ),
  ),
  CoachClient(
    id: 'client-b',
    fullName: 'هشام فؤاد',
    planName: 'بيسك',
    sessionsThisWeek: 1,
    joinedOn: DateTime(2026, 12, 1),
    answers: const ClientAnswers(
      goal: 'lose_weight',
      experience: 'beginner',
      daysPerWeek: 2,
      environment: 'home',
      weightKg: 97,
      heightCm: 176,
      completed: true,
    ),
  ),
  const CoachClient(id: 'client-c'),
];

final List<TrainingProgram> seedPrograms = [
  TrainingProgram(
    id: 'program-a',
    title: 'قوة 6 أسابيع',
    weeks: 6,
    goal: 'build_muscle',
    assignedClients: 1,
    days: [
      for (var week = 1; week <= 6; week++)
        for (final day in [1, 3, 5])
          ProgramDay(
            weekIndex: week,
            dayOfWeek: day,
            label: day == 1 ? 'سفلي أ' : (day == 3 ? 'علوي أ' : 'سفلي ب'),
            workoutId: day == 1 ? 'session-a' : null,
            workoutTitle: day == 1 ? 'سفلي أ' : null,
          ),
    ],
  ),
];

const List<CoachSession> seedSessions = [
  CoachSession(
    id: 'session-a',
    title: 'سفلي أ',
    description: 'أرجل',
    durationMinutes: 55,
    exercises: [
      SessionExercise(name: 'Back Squat', sets: 5, reps: '5', restSeconds: 180),
      SessionExercise(name: 'Romanian Deadlift', sets: 3, reps: '8', restSeconds: 120),
      SessionExercise(name: 'Leg Press', sets: 3, reps: '12', restSeconds: 90),
    ],
    assignedThisWeek: 2,
  ),
];

final List<Assignment> seedAssignments = [
  Assignment(
    id: 'assignment-a',
    clientId: 'client-a',
    clientName: 'نور الشربيني',
    title: 'سفلي أ',
    scheduledFor: DateTime(2026, 12, 14, 19, 0),
    status: 'scheduled',
    programId: 'program-a',
    programTitle: 'قوة 6 أسابيع',
    sent: true,
  ),
  Assignment(
    id: 'assignment-b',
    clientId: 'client-b',
    clientName: 'هشام فؤاد',
    title: 'جسم كامل',
    scheduledFor: DateTime(2026, 12, 14, 21, 30),
    status: 'scheduled',
    sent: true,
  ),
  Assignment(
    id: 'assignment-c',
    clientId: 'client-a',
    clientName: 'نور الشربيني',
    title: 'علوي أ',
    scheduledFor: DateTime(2026, 12, 16, 19, 0),
    status: 'scheduled',
    programId: 'program-a',
    programTitle: 'قوة 6 أسابيع',
    sent: true,
  ),
];

const List<CoachMeal> seedMeals = [
  CoachMeal(
      id: 'meal-a',
      nameEn: 'Grilled chicken bowl',
      nameAr: 'بول فراخ مشوية',
      kcal: 540,
      proteinG: 48,
      carbsG: 52,
      fatG: 14),
  CoachMeal(
      id: 'meal-b',
      nameEn: 'Lentil soup',
      nameAr: 'شوربة عدس',
      kcal: 230,
      proteinG: 12,
      carbsG: 34,
      fatG: 5),
  CoachMeal(
      id: 'meal-c',
      nameEn: 'Greek yogurt',
      nameAr: 'زبادي يوناني',
      kcal: 130,
      proteinG: 17,
      carbsG: 8,
      fatG: 3),
];

final List<Conversation> seedConversations = [
  Conversation(
    clientId: 'client-a',
    name: 'نور الشربيني',
    lastBody: 'هو أنا أنزل بنفس الوزن بكرة؟',
    lastAt: DateTime(2026, 12, 14, 17, 20),
    unread: 2,
  ),
  Conversation(
    clientId: 'client-b',
    name: 'هشام فؤاد',
    lastBody: 'تمام يا كابتن، هبعتلك صورة الوجبة',
    lastAt: DateTime(2026, 12, 14, 12, 5),
  ),
];

final List<ChatMessage> seedThread = [
  ChatMessage(
    id: 'message-0a',
    body: 'النهاردة جلسة الساق صح؟',
    sentAt: DateTime(2026, 12, 14, 16, 5),
    fromMe: false,
    readAt: DateTime(2026, 12, 14, 16, 8),
  ),
  ChatMessage(
    id: 'message-0b',
    body: 'أيوه، سفلي أ الساعة 7 في الجيم',
    sentAt: DateTime(2026, 12, 14, 16, 10),
    fromMe: true,
    readAt: DateTime(2026, 12, 14, 16, 11),
  ),
  ChatMessage(
    id: 'message-0c',
    body: 'تمام. ركبتي لسه فيها وجع خفيف من الأسبوع اللي فات',
    sentAt: DateTime(2026, 12, 14, 16, 12),
    fromMe: false,
    readAt: DateTime(2026, 12, 14, 16, 13),
  ),
  ChatMessage(
    id: 'message-0d',
    body: 'خلّينا على السكوات بالبار فاضي النهاردة، ونشوف الركبة بعد التسخين',
    sentAt: DateTime(2026, 12, 14, 16, 14),
    fromMe: true,
    readAt: DateTime(2026, 12, 14, 16, 15),
  ),
  ChatMessage(
    id: 'message-0e',
    body: 'ماشي يا كابتن، هجهز قبل الميعاد',
    sentAt: DateTime(2026, 12, 14, 16, 20),
    fromMe: false,
    readAt: DateTime(2026, 12, 14, 16, 24),
  ),
  ChatMessage(
    id: 'message-a',
    body: 'هو أنا أنزل بنفس الوزن بكرة؟',
    sentAt: DateTime(2026, 12, 14, 17, 20),
    fromMe: false,
    readAt: DateTime(2026, 12, 14, 17, 40),
  ),
  ChatMessage(
    id: 'message-b',
    body: 'أيوه، نفس الوزن. لو حسّيت إن آخر سِت خفيفة زوّد 2.5 كيلو.',
    sentAt: DateTime(2026, 12, 14, 17, 42),
    fromMe: true,
    readAt: DateTime(2026, 12, 14, 17, 55),
  ),
  ChatMessage(
    id: 'message-c',
    body: 'تمام، وكمان عايز أعدّل الفطار',
    sentAt: DateTime(2026, 12, 14, 18, 2),
    fromMe: false,
  ),
  ChatMessage(
    id: 'message-d',
    body: 'والغدا كمان لو ينفع، بحس إني بجوع بعد التمرين',
    sentAt: DateTime(2026, 12, 14, 18, 26),
    fromMe: false,
  ),
];

const List<CatalogueFood> seedCatalogue = [
  CatalogueFood(
      fdcId: 171077,
      nameEn: 'Chicken breast, roasted',
      nameAr: 'صدور فراخ مشوية',
      kcal: 165,
      proteinG: 31),
  CatalogueFood(
      fdcId: 173944,
      nameEn: 'Rice, white, cooked',
      nameAr: 'أرز أبيض مسلوق',
      kcal: 130,
      proteinG: 2.7),
];

/// Answers from the rows above, and can be told to fail one client's read so the
/// failure state is proven on the same screen.
class SeededBackend extends DemoBackend {
  SeededBackend({this.failingClientId}) : super(instant: true, at: seedNow);

  final String? failingClientId;

  @override
  Future<List<CoachClient>> loadClients() async => seedClients;

  @override
  Future<ClientDetail> loadDetail(String clientId) async {
    if (clientId == failingClientId) throw StateError('the read did not come back');
    final client = seedClients.firstWhere((c) => c.id == clientId);
    return ClientDetail(
      client: client,
      upcoming: seedAssignments.where((a) => a.clientId == clientId).toList(),
    );
  }

  @override
  Future<List<TrainingProgram>> loadPrograms() async => seedPrograms;

  @override
  Future<List<CoachSession>> loadSessions() async => seedSessions;

  @override
  Future<List<Assignment>> loadUpcoming({int limit = 20}) async => seedAssignments;

  @override
  Future<List<Assignment>> loadForDay(DateTime day) async => seedAssignments
      .where((a) => a.scheduledFor.day == day.day && a.scheduledFor.month == day.month)
      .toList();

  @override
  Future<List<CoachMeal>> loadMeals({String query = ''}) async => seedMeals;

  @override
  Future<List<CatalogueFood>> searchCatalogue(String query) async => seedCatalogue;

  @override
  Future<Either<ChatFailure, List<Conversation>>> loadConversations() async =>
      Right(seedConversations);

  @override
  Future<Either<ChatFailure, List<ChatMessage>>> loadThread(String clientId,
          {DateTime? before, int limit = 100}) async =>
      Right(seedThread);
}
