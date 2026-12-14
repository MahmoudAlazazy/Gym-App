import '../entities/coach_client.dart';
import '../repositories/coach_clients_repository.dart';

class LoadMyClients {
  const LoadMyClients(this._repository);

  final CoachClientsRepository _repository;

  Future<List<CoachClient>> call() => _repository.myClients();
}
