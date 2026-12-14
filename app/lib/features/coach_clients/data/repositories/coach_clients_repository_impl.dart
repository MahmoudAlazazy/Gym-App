import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/coach_client.dart';
import '../../domain/repositories/coach_clients_repository.dart';
import '../datasources/coach_clients_remote_data_source.dart';

class CoachClientsRepositoryImpl implements CoachClientsRepository {
  const CoachClientsRepositoryImpl(this._remote);

  final CoachClientsRemoteDataSource _remote;

  @override
  Future<List<CoachClient>> myClients() async {
    try {
      return await _remote.myClients();
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }
}
