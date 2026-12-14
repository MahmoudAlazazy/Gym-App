import '../../../core/state/controller.dart';
import '../../clients/data/clients_repository.dart';
import '../../meals/data/meals_repository.dart';
import '../../sessions/data/assignments_repository.dart';
import '../../sessions/domain/coach_session.dart';

/// The dashboard's numbers, all of them counted from the database on every
/// load. Nothing here is a placeholder: a coach with no clients sees zeros.
class HomeController extends Controller {
  HomeController({
    required this.clients,
    required this.assignments,
    required this.meals,
  });

  final ClientsRepository clients;
  final AssignmentsRepository assignments;
  final MealsRepository meals;

  int activeClients = 0;
  int sessionsToday = 0;
  int unreadMessages = 0;
  int mealsInLibrary = 0;
  List<Assignment> today = const [];
  Assignment? next;

  Future<void> load() async {
    await run(() async {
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
