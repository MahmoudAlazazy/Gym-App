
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
/// One page of the roster, and whether another page follows.
class ClientsPage {
  const ClientsPage({required this.items, this.hasMore = false});

  final List<CoachClient> items;
  final bool hasMore;
}

/// A roster that can be read a page at a time.
///
/// Separate from [ClientsRepository] on purpose: a demo or a test that only
/// knows how to hand back the whole list keeps working, and the screen asks for
/// a page only when the repository in front of it can serve one.
abstract class PagedClientsRepository {
  Future<ClientsPage> loadClientsPage({int page, int limit});
}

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
