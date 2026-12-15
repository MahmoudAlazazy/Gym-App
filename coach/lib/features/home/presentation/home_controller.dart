import '../../../core/state/controller.dart';
import '../../clients/data/clients_repository.dart';
import '../../meals/data/meals_repository.dart';
import '../../sessions/data/assignments_repository.dart';
import '../../sessions/domain/coach_session.dart';
import '../data/api_home_source.dart';

/// The dashboard's numbers, all of them counted from the database on every
/// load. Nothing here is a placeholder: a coach with no clients sees zeros.
class HomeController extends Controller {
  HomeController({
    required this.clients,
    required this.assignments,
    required this.meals,
    this.apiHome,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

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

  int activeClients = 0;
  int sessionsToday = 0;
  int unreadMessages = 0;
  int mealsInLibrary = 0;

  /// Clips waiting for him to look at. The same number the form-check list
  /// counts, read from the same payload.
  int formChecksWaiting = 0;
  List<Assignment> today = const [];
  Assignment? next;

  Future<void> load() async {
    await run(() async {
      final fromApi = apiHome;
      if (fromApi != null) {
        final snapshot = await fromApi.load();
        activeClients = snapshot.activeClients;
        sessionsToday = snapshot.sessionsToday;
        unreadMessages = snapshot.unreadMessages;
        mealsInLibrary = snapshot.mealsInLibrary;
        formChecksWaiting = snapshot.formChecksWaiting;
        today = snapshot.today;
        next = snapshot.next;
        return;
      }
      final list = await clients.loadClients();
      activeClients = list.length;
      unreadMessages = list.fold(0, (sum, c) => sum + c.unreadMessages);
      today = await assignments.loadForDay(_clock());
      sessionsToday = today.length;
      final upcoming = await assignments.loadUpcoming(limit: 8);
      next = null;
      for (final assignment in upcoming) {
        if (assignment.status == 'scheduled' || assignment.status == 'in_progress') {
          next = assignment;
          break;
        }
      }
      mealsInLibrary = (await meals.loadMeals()).length;
    });
  }
}
