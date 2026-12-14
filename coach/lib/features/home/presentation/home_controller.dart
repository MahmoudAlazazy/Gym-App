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
  });

  final ClientsRepository clients;
  final AssignmentsRepository assignments;
  final MealsRepository meals;

  /// When the API answers for the dashboard it answers for all of it; the
  /// repositories are the fallback, so no number comes from two places.
  final ApiHomeSource? apiHome;

  int activeClients = 0;
  int sessionsToday = 0;
  int unreadMessages = 0;
  int mealsInLibrary = 0;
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
        today = snapshot.today;
        next = snapshot.next;
        return;
      }
      final list = await clients.loadClients();
      activeClients = list.length;
      unreadMessages = list.fold(0, (sum, c) => sum + c.unreadMessages);
      today = await assignments.loadForDay(DateTime.now());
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
