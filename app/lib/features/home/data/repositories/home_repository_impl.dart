import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/home_overview.dart';
import '../../domain/repositories/home_repository.dart';
import '../datasources/home_remote_data_source.dart';

class HomeRepositoryImpl implements HomeRepository {
  const HomeRepositoryImpl(this._remote);

  final HomeRemoteDataSource _remote;

  @override
  Future<HomeOverview> load({required DateTime today}) async {
    try {
      return await _remote.load(today: today);
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }
}
