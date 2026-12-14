import '../entities/coach_client.dart';

/// The coach's own client list.
abstract interface class CoachClientsRepository {
  Future<List<CoachClient>> myClients();
}
