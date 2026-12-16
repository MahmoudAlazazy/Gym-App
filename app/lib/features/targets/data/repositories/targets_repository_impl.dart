import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/nutrition_target.dart';
import '../../domain/entities/target_suggestion.dart';
import '../../domain/entities/targets_view.dart';
import '../../domain/repositories/targets_repository.dart';
import '../datasources/targets_remote_data_source.dart';

class TargetsRepositoryImpl implements TargetsRepository {
  const TargetsRepositoryImpl(this._remote);

  final TargetsRemoteDataSource _remote;

  @override
  Future<TargetsView> current(String clientId) =>
      _guard(() => _remote.current(clientId));

  @override
  Future<NutritionTarget> suggest(
          String clientId, TargetSuggestion suggestion) =>
      _guard(() => _remote.suggest(clientId, suggestion));

  @override
  Future<NutritionTarget> accept({
    required int energyKcal,
    required int proteinG,
    required int carbG,
    required int fatG,
  }) =>
      _guard(() => _remote.accept(
            energyKcal: energyKcal,
            proteinG: proteinG,
            carbG: carbG,
            fatG: fatG,
          ));

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on AppException {
      rethrow;
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }
}
