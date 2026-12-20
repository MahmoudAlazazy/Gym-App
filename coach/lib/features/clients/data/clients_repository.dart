import 'package:fit_club_coach/core/utils/app_clock.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/error/app_exception.dart';
import '../../sessions/domain/coach_session.dart';
import '../domain/client_answers.dart';
import '../domain/client_detail.dart';
import '../domain/coach_client.dart';
import '../domain/nutrition_targets.dart';

/// The coach's clients and everything the app shows about one of them.
///
/// A client appears here while his subscription is active: that is what
/// `is_my_client()` checks, and it is also what lets the coach read the
/// client's profile row at all. The reads are narrow and named, and the join
/// happens here rather than in a view, so a project missing an optional table
/// still shows the clients.
abstract class ClientsRepository {
  Future<List<CoachClient>> loadClients();

  Future<ClientDetail> loadDetail(String clientId);

  /// Approves a client's targets: the numbers become his, and his own screen
  /// stops waiting for a coach. This is the coach's decision, so it exists only
  /// on this side of the app.
  Future<void> approveTargets(String clientId, TargetNumbers numbers);

  /// Takes the photo off one meal the client logged. The entry and its numbers
  /// stay: only the picture goes. A photo that is not there is not an error.
  Future<void> removeMealPhoto(String clientId, String mealId) async {}
}

class SupabaseClientsRepository implements ClientsRepository {
  SupabaseClientsRepository(this._db);

  final SupabaseClient _db;

  /// The bucket path is cleared, so the row stops pointing at a picture. The
  /// entry keeps its meal, its note and its numbers.
  @override
  Future<void> removeMealPhoto(String clientId, String mealId) async {
    await _db
        .from('meal_photos')
        .update({'storage_path': null})
        .eq('id', mealId)
        .eq('client_id', clientId);
  }

  String get _coachId {
    final id = _db.auth.currentUser?.id;
    if (id == null) throw StateError('not signed in');
    return id;
  }

  @override
  Future<List<CoachClient>> loadClients() async {
    final coachId = _coachId;

    final subs = await _db
        .from('subscriptions')
        .select('client_id, plan_id, created_at')
        .eq('coach_id', coachId)
        .eq('status', 'active');
    if (subs.isEmpty) return const [];

    final clientIds = <String>{
      for (final row in subs)
        if (row['client_id'] != null) row['client_id'] as String,
    };
    final planIds = <String>{
      for (final row in subs)
        if (row['plan_id'] != null) row['plan_id'] as String,
    };

    final results = await Future.wait<Object?>([
      _profiles(clientIds),
      _plans(planIds),
      _assignments(coachId),
      _programs(coachId),
      _answers(clientIds),
      _chat(clientIds, coachId),
    ]);

    final profiles = results[0] as Map<String, _ProfileRow>;
    final plans = results[1] as Map<String, String>;
    final assignments = results[2] as List<_AssignmentRow>;
    final programs = results[3] as Map<String, _ProgramRow>;
    final answers = results[4] as Map<String, ClientAnswers>;
    final chat = results[5] as Map<String, _ChatSummary>;

    final today = AppClock.now();
    final monday = DateTime(today.year, today.month, today.day)
        .subtract(Duration(days: today.weekday - 1));

    final clients = <CoachClient>[];
    for (final sub in subs) {
      final id = sub['client_id'] as String?;
      if (id == null) continue;
      final profile = profiles[id];
      final mine = assignments.where((a) => a.clientId == id).toList();
      final done = mine.where((a) => a.status == 'done').toList()
        ..sort((a, b) => b.scheduledFor.compareTo(a.scheduledFor));
      final upcoming = mine
          .where((a) => a.status == 'scheduled' || a.status == 'in_progress')
          .where((a) => !a.scheduledFor.isBefore(DateTime(today.year, today.month, today.day)))
          .toList()
        ..sort((a, b) => a.scheduledFor.compareTo(b.scheduledFor));
      final program = _latestProgram(mine, programs);
      final summary = chat[id];

      clients.add(CoachClient(
        id: id,
        fullName: profile?.fullName,
        avatarUrl: profile?.avatarUrl,
        phone: profile?.phone,
        planName: plans[sub['plan_id'] as String?],
        programTitle: program?.title,
        programWeek: program == null ? null : _weekOf(program, mine, today),
        programWeeks: program?.weeks,
        sessionsThisWeek: done.where((a) => !a.scheduledFor.isBefore(monday)).length,
        lastTrainedOn: done.isEmpty ? null : done.first.scheduledFor,
        joinedOn: _date(sub['created_at']),
        answers: answers[id],
        unreadMessages: summary?.unread ?? 0,
        lastMessage: summary?.body,
        lastMessageAt: summary?.at,
        nextSessionOn: upcoming.isEmpty ? null : upcoming.first.scheduledFor,
        nextSessionTitle: upcoming.isEmpty ? null : upcoming.first.title,
      ));
    }

    clients.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return clients;
  }

  @override
  Future<ClientDetail> loadDetail(String clientId) async {
    final coachId = _coachId;
    final clients = await loadClients();
    final client = clients.firstWhere(
      (c) => c.id == clientId,
      orElse: () => CoachClient(id: clientId),
    );

    final results = await Future.wait<Object?>([
      _clientAssignments(clientId, coachId),
      _recentMeals(clientId, coachId),
    ]);
    final rows = results[0] as List<_AssignmentRow>;
    final meals = results[1] as List<MealCheckIn>;

    final today = AppClock.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final upcoming = rows
        .where((a) => a.status == 'scheduled' || a.status == 'in_progress')
        .where((a) => !a.scheduledFor.isBefore(startOfDay))
        .toList()
      ..sort((a, b) => a.scheduledFor.compareTo(b.scheduledFor));
    final done = rows.where((a) => a.status == 'done').toList()
      ..sort((a, b) => b.scheduledFor.compareTo(a.scheduledFor));

    return ClientDetail(
      client: client,
      upcoming: [
        for (final a in upcoming.take(10))
          Assignment(
            id: a.id,
            clientId: clientId,
            clientName: client.name,
            title: a.title,
            scheduledFor: a.scheduledFor,
            status: a.status,
            programId: a.programId,
            programTitle: a.programTitle,
            sent: a.sent,
          ),
      ],
      recentDone: [
        for (final a in done.take(6))
          Assignment(
            id: a.id,
            clientId: clientId,
            clientName: client.name,
            title: a.title,
            scheduledFor: a.scheduledFor,
            status: a.status,
            programId: a.programId,
            programTitle: a.programTitle,
            sent: a.sent,
          ),
      ],
      recentMeals: meals,
    );
  }

  /// The legacy Supabase path never wrote an approved target from the coach
  /// side, and guessing at its policies now would let a button look like it
  /// worked when nothing was stored. It refuses out loud instead.
  @override
  Future<void> approveTargets(String clientId, TargetNumbers numbers) async {
    throw const AppException(
      'Approving nutrition targets needs the FIT CLUB API.',
      code: 'api_required',
    );
  }

  Future<Map<String, _ProfileRow>> _profiles(Set<String> ids) async {
    final rows = await _db
        .from('profiles')
        .select('id, full_name, avatar_url, phone')
        .inFilter('id', ids.toList());
    return {
      for (final row in rows)
        row['id'] as String: _ProfileRow(
          fullName: row['full_name'] as String?,
          avatarUrl: row['avatar_url'] as String?,
          phone: row['phone'] as String?,
        ),
    };
  }

  Future<Map<String, String>> _plans(Set<String> ids) async {
    if (ids.isEmpty) return const {};
    final rows = await _db.from('plans').select('id, name').inFilter('id', ids.toList());
    return {for (final row in rows) row['id'] as String: row['name'] as String};
  }

  Future<List<_AssignmentRow>> _assignments(String coachId) async {
    final rows = await _db
        .from('workout_assignments')
        .select('id, client_id, program_id, workout_id, scheduled_for, status, sent_at')
        .eq('coach_id', coachId);
    return _assignmentRows(rows);
  }

  Future<List<_AssignmentRow>> _clientAssignments(String clientId, String coachId) async {
    final rows = await _db
        .from('workout_assignments')
        .select('id, client_id, program_id, workout_id, scheduled_for, status, sent_at')
        .eq('coach_id', coachId)
        .eq('client_id', clientId)
        .order('scheduled_for', ascending: false)
        .limit(60);
    final parsed = _assignmentRows(rows);
    if (parsed.isEmpty) return const [];

    // Titles: the session's own title, and the program's when one is attached.
    final workoutIds = <String>{
      for (final a in parsed)
        if (a.workoutId != null) a.workoutId!,
    };
    final programIds = <String>{
      for (final a in parsed)
        if (a.programId != null) a.programId!,
    };
    final workouts = workoutIds.isEmpty
        ? const <String, String>{}
        : {
            for (final row in await _db
                .from('workouts')
                .select('id, title')
                .inFilter('id', workoutIds.toList()))
              row['id'] as String: row['title'] as String,
          };
    final programs = programIds.isEmpty
        ? const <String, String>{}
        : {
            for (final row in await _db
                .from('training_programs')
                .select('id, title')
                .inFilter('id', programIds.toList()))
              row['id'] as String: row['title'] as String,
          };
    return [
      for (final a in parsed)
        a.copyWith(
          title: a.workoutId == null ? '' : (workouts[a.workoutId] ?? ''),
          programTitle: a.programId == null ? null : programs[a.programId],
        ),
    ];
  }

  List<_AssignmentRow> _assignmentRows(List<Map<String, dynamic>> rows) => [
        for (final row in rows)
          if (row['client_id'] != null && row['scheduled_for'] != null)
            _AssignmentRow(
              id: (row['id'] as String?) ?? '',
              clientId: row['client_id'] as String,
              workoutId: row['workout_id'] as String?,
              programId: row['program_id'] as String?,
              scheduledFor: DateTime.parse(row['scheduled_for'] as String),
              status: (row['status'] as String?) ?? 'scheduled',
              sent: row['sent_at'] != null,
            ),
      ];

  /// The current answers for these clients, through the same view the client's
  /// own screen reads. A project without the table answers empty rather than
  /// failing the whole list.
  Future<Map<String, ClientAnswers>> _answers(Set<String> clientIds) async {
    try {
      final rows = await _db
          .from('current_goal_profile')
          .select('client_id, goal, weight_kg, height_cm, age, experience, '
              'days_per_week, environment, injuries, preferred_time, completed_at')
          .inFilter('client_id', clientIds.toList());
      return {
        for (final row in rows)
          if (row['client_id'] != null)
            row['client_id'] as String: ClientAnswers(
              goal: row['goal'] as String?,
              weightKg: (row['weight_kg'] as num?)?.toDouble(),
              heightCm: (row['height_cm'] as num?)?.toDouble(),
              age: (row['age'] as num?)?.toInt(),
              experience: row['experience'] as String?,
              daysPerWeek: (row['days_per_week'] as num?)?.toInt(),
              environment: row['environment'] as String?,
              injuries: row['injuries'] as String?,
              preferredTime: row['preferred_time'] as String?,
              completed: row['completed_at'] != null,
            ),
      };
    } on PostgrestException catch (error) {
      if (error.code == '42P01' || error.code == 'PGRST205') return const {};
      rethrow;
    }
  }

  /// The last message and the unread count per client, from the coach's own
  /// side of the thread.
  Future<Map<String, _ChatSummary>> _chat(Set<String> clientIds, String coachId) async {
    try {
      final rows = await _db
          .from('chat_messages')
          .select('client_id, sender_id, body, created_at, read_at')
          .eq('coach_id', coachId)
          .order('created_at', ascending: false)
          .limit(600);
      final summary = <String, _ChatSummary>{};
      for (final row in rows) {
        final clientId = row['client_id'] as String?;
        if (clientId == null || !clientIds.contains(clientId)) continue;
        final at = DateTime.parse(row['created_at'] as String).toLocal();
        final fromClient = row['sender_id'] == clientId;
        final unread = fromClient && row['read_at'] == null;
        final existing = summary[clientId];
        summary[clientId] = _ChatSummary(
          body: existing?.body ?? (row['body'] as String?),
          at: existing?.at ?? at,
          unread: (existing?.unread ?? 0) + (unread ? 1 : 0),
        );
      }
      return summary;
    } on PostgrestException catch (error) {
      if (error.code == '42P01' || error.code == 'PGRST205') return const {};
      rethrow;
    }
  }

  Future<List<MealCheckIn>> _recentMeals(String clientId, String coachId) async {
    List<Map<String, dynamic>> rows;
    try {
      rows = await _db
          .from('meal_photos')
          .select('id, meal_type, note, calories, storage_path, taken_at, library_meal_id')
          .eq('client_id', clientId)
          .eq('coach_id', coachId)
          .order('taken_at', ascending: false)
          .limit(12);
    } on PostgrestException {
      return const [];
    }
    if (rows.isEmpty) return const [];

    final libraryIds = <String>{
      for (final row in rows)
        if (row['library_meal_id'] != null) row['library_meal_id'] as String,
    };
    final libraryNames = libraryIds.isEmpty
        ? const <String, String>{}
        : {
            for (final row in await _db
                .from('coach_meals')
                .select('id, name_en, name_ar')
                .inFilter('id', libraryIds.toList()))
              row['id'] as String: ((row['name_ar'] as String?)?.trim().isNotEmpty ?? false)
                  ? row['name_ar'] as String
                  : row['name_en'] as String,
          };

    final meals = <MealCheckIn>[];
    for (final row in rows) {
      final path = row['storage_path'] as String?;
      String? url;
      if (path != null && path.isNotEmpty) {
        try {
          url = await _db.storage.from('meals').createSignedUrl(path, 3600);
        } on StorageException {
          url = null;
        }
      }
      meals.add(MealCheckIn(
        id: row['id'] as String,
        mealType: (row['meal_type'] as String?) ?? 'lunch',
        takenAt: DateTime.parse(row['taken_at'] as String).toLocal(),
        note: row['note'] as String?,
        calories: (row['calories'] as num?)?.toInt(),
        photoUrl: url,
        libraryMealName: libraryNames[row['library_meal_id']],
      ));
    }
    return meals;
  }

  Future<Map<String, _ProgramRow>> _programs(String coachId) async {
    final rows = await _db
        .from('training_programs')
        .select('id, title, weeks')
        .eq('coach_id', coachId);
    return {
      for (final row in rows)
        row['id'] as String: _ProgramRow(
          title: row['title'] as String,
          weeks: (row['weeks'] as num?)?.toInt() ?? 4,
        ),
    };
  }

  _ProgramRow? _latestProgram(List<_AssignmentRow> mine, Map<String, _ProgramRow> programs) {
    final withProgram = mine.where((a) => a.programId != null).toList()
      ..sort((a, b) => b.scheduledFor.compareTo(a.scheduledFor));
    if (withProgram.isEmpty) return null;
    return programs[withProgram.first.programId];
  }

  /// The program week he is in now, counted from its first scheduled day.
  int _weekOf(_ProgramRow program, List<_AssignmentRow> mine, DateTime today) {
    final dates = mine.where((a) => a.programId != null).map((a) => a.scheduledFor).toList()
      ..sort();
    if (dates.isEmpty) return 1;
    final elapsed = DateTime(today.year, today.month, today.day)
        .difference(DateTime(dates.first.year, dates.first.month, dates.first.day))
        .inDays;
    final week = elapsed < 0 ? 1 : elapsed ~/ 7 + 1;
    return week > program.weeks ? program.weeks : week;
  }

  static DateTime? _date(Object? value) {
    if (value is! String) return null;
    return DateTime.tryParse(value)?.toLocal();
  }
}

class _ProfileRow {
  const _ProfileRow({this.fullName, this.avatarUrl, this.phone});

  final String? fullName;
  final String? avatarUrl;
  final String? phone;
}

class _ProgramRow {
  const _ProgramRow({required this.title, required this.weeks});

  final String title;
  final int weeks;
}

class _ChatSummary {
  const _ChatSummary({this.body, this.at, this.unread = 0});

  final String? body;
  final DateTime? at;
  final int unread;
}

class _AssignmentRow {
  const _AssignmentRow({
    required this.id,
    required this.clientId,
    required this.scheduledFor,
    required this.status,
    this.workoutId,
    this.programId,
    this.title = '',
    this.programTitle,
    this.sent = false,
  });

  final String id;
  final String clientId;
  final String? workoutId;
  final String? programId;
  final DateTime scheduledFor;
  final String status;
  final String title;
  final String? programTitle;
  final bool sent;

  _AssignmentRow copyWith({String? title, String? programTitle}) => _AssignmentRow(
        id: id,
        clientId: clientId,
        workoutId: workoutId,
        programId: programId,
        scheduledFor: scheduledFor,
        status: status,
        title: title ?? this.title,
        programTitle: programTitle ?? this.programTitle,
        sent: sent,
      );
}
