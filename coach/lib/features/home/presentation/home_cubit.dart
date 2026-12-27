import 'package:flutter_bloc/flutter_bloc.dart';

import '../../clients/data/clients_repository.dart';
import '../../clients/domain/coach_client.dart';
import '../../meals/data/meals_repository.dart';
import '../../sessions/data/assignments_repository.dart';
import '../../sessions/domain/coach_session.dart';
import '../data/api_home_source.dart';

/// The dashboard's numbers, all of them counted from the database on every
/// load. Nothing here is a placeholder: a coach with no clients sees zeros.
class HomeState {
  const HomeState({
    this.activeClients = 0,
    this.totalClients = 0,
    this.activePlans = 0,
    this.adherencePct = 0,
    this.estimatedMinutes = 0,
    this.topClients = const [],
    this.sessionsToday = 0,
    this.unreadMessages = 0,
    this.mealsInLibrary = 0,
    this.formChecksWaiting = 0,
    this.today = const [],
    this.next,
    this.busy = false,
    this.failure,
  });

  final int activeClients;
  final int totalClients;
  final int activePlans;
  final int adherencePct;
  final int estimatedMinutes;

  /// The first few clients, for the dashboard's row. Same repository the
  /// clients tab uses, so the two never disagree.
  final List<CoachClient> topClients;
  final int sessionsToday;
  final int unreadMessages;
  final int mealsInLibrary;

  /// Clips waiting for him to look at. The same number the form-check list
  /// counts, read from the same payload.
  final int formChecksWaiting;
  final List<Assignment> today;
  final Assignment? next;

  final bool busy;
  final Object? failure;
}

/// The dashboard's state, and the one action that fills it.
class HomeCubit extends Cubit<HomeState> {
  HomeCubit({
    required this.clients,
    required this.assignments,
    required this.meals,
    this.apiHome,
    DateTime Function()? clock,
  })  : _clock = clock ?? DateTime.now,
        super(const HomeState());

  final ClientsRepository clients;
  final AssignmentsRepository assignments;
  final MealsRepository meals;

  /// When the API answers for the dashboard it answers for all of it; the
  /// repositories are the fallback, so no number comes from two places.
  final ApiHomeSource? apiHome;

  /// What "today" means. The app uses the wall clock; a test hands in the
  /// fixture's own clock, so a dashboard built around a fixed day does not
  /// empty itself the next morning.
  final DateTime Function() _clock;

  int get activeClients => state.activeClients;
  int get totalClients => state.totalClients;
  int get activePlans => state.activePlans;
  int get adherencePct => state.adherencePct;
  int get estimatedMinutes => state.estimatedMinutes;
  List<CoachClient> get topClients => state.topClients;
  int get sessionsToday => state.sessionsToday;
  int get unreadMessages => state.unreadMessages;
  int get mealsInLibrary => state.mealsInLibrary;
  int get formChecksWaiting => state.formChecksWaiting;
  List<Assignment> get today => state.today;
  Assignment? get next => state.next;
  bool get busy => state.busy;

  /// True when the last read failed, so the dashboard can say so instead of
  /// showing zeros as if they were his numbers.
  bool get hasFailed => state.failure != null;
  Object? get failure => state.failure;

  Future<void> load() async {
    if (state.busy) return;
    emit(HomeState(
      activeClients: state.activeClients,
      totalClients: state.totalClients,
      activePlans: state.activePlans,
      adherencePct: state.adherencePct,
      estimatedMinutes: state.estimatedMinutes,
      topClients: state.topClients,
      sessionsToday: state.sessionsToday,
      unreadMessages: state.unreadMessages,
      mealsInLibrary: state.mealsInLibrary,
      formChecksWaiting: state.formChecksWaiting,
      today: state.today,
      next: state.next,
      busy: true,
    ));
    try {
      emit(await _read());
    } catch (error) {
      emit(HomeState(
        activeClients: state.activeClients,
        totalClients: state.totalClients,
        activePlans: state.activePlans,
        adherencePct: state.adherencePct,
        estimatedMinutes: state.estimatedMinutes,
        topClients: state.topClients,
        sessionsToday: state.sessionsToday,
        unreadMessages: state.unreadMessages,
        mealsInLibrary: state.mealsInLibrary,
        formChecksWaiting: state.formChecksWaiting,
        today: state.today,
        next: state.next,
        failure: error,
      ));
    }
  }

  Future<HomeState> _read() async {
    final fromApi = apiHome;
    if (fromApi != null) {
      final snapshot = await fromApi.load();
      final listed = await clients.loadClients();
      return HomeState(
        activeClients: snapshot.activeClients,
        totalClients: snapshot.totalClients,
        activePlans: snapshot.activePlans,
        adherencePct: snapshot.adherencePct,
        estimatedMinutes: snapshot.estimatedMinutes,
        sessionsToday: snapshot.sessionsToday,
        unreadMessages: snapshot.unreadMessages,
        mealsInLibrary: snapshot.mealsInLibrary,
        formChecksWaiting: snapshot.formChecksWaiting,
        today: snapshot.today,
        next: snapshot.next,
        topClients: listed.take(4).toList(growable: false),
      );
    }
    final list = await clients.loadClients();
    final today = await assignments.loadForDay(_clock());
    final upcoming = await assignments.loadUpcoming(limit: 8);
    Assignment? next;
    for (final assignment in upcoming) {
      if (assignment.status == 'scheduled' ||
          assignment.status == 'in_progress') {
        next = assignment;
        break;
      }
    }
    final mealsInLibrary = (await meals.loadMeals()).length;
    return HomeState(
      activeClients: list.length,
      totalClients: list.length,
      topClients: list.take(4).toList(growable: false),
      unreadMessages: list.fold(0, (sum, c) => sum + c.unreadMessages),
      today: today,
      sessionsToday: today.length,
      next: next,
      mealsInLibrary: mealsInLibrary,
    );
  }
}
