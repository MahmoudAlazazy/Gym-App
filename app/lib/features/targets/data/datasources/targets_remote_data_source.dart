import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/nutrition_target.dart';
import '../../domain/entities/targets_view.dart';
import '../../domain/entities/target_suggestion.dart';

/// `public.nutrition_targets`, through the view that only exposes approved rows.
class TargetsRemoteDataSource {
  const TargetsRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const _columns = 'id, energy_kcal, protein_g, carb_g, fat_g, source, '
      'approved_at, effective_from';

  Future<TargetsView> current(String clientId) async {
    final List<Map<String, dynamic>> rows = await _client
        .from('current_nutrition_target')
        .select(
            'client_id, effective_from, energy_kcal, protein_g, carb_g, fat_g')
        .eq('client_id', clientId)
        .limit(1);
    if (rows.isEmpty) return TargetsView.empty;
    final row = rows.first;
    return TargetsView(
        hasCoach: false,
        target: NutritionTarget(
          id: clientId,
          energyKcal: (row['energy_kcal'] as num?)?.round() ?? 0,
          proteinG: (row['protein_g'] as num?)?.round() ?? 0,
          carbG: (row['carb_g'] as num?)?.round() ?? 0,
          fatG: (row['fat_g'] as num?)?.round() ?? 0,
          source: 'coach',
          effectiveFrom: row['effective_from'] == null
              ? null
              : DateTime.parse(row['effective_from'] as String),
        ));
  }

  Future<NutritionTarget> suggest(String clientId, TargetSuggestion s) async {
    final List<Map<String, dynamic>> rows = await _client
        .from('nutrition_targets')
        .insert({
          'client_id': clientId,
          'energy_kcal': s.energyKcal,
          'protein_g': s.proteinG,
          'carb_g': s.carbG,
          'fat_g': s.fatG,
          'source': 'suggested',
          // approved_at and approved_by stay null: a suggestion is not a target.
        })
        .select(_columns)
        .limit(1);
    return _map(rows.first);
  }

  Future<NutritionTarget> accept({
    required int energyKcal,
    required int proteinG,
    required int carbG,
    required int fatG,
  }) async {
    final List<Map<String, dynamic>> rows = await _client
        .from('nutrition_targets')
        .insert({
          'client_id': _client.auth.currentUser?.id,
          'energy_kcal': energyKcal,
          'protein_g': proteinG,
          'carb_g': carbG,
          'fat_g': fatG,
          'source': 'client',
          'approved_at': DateTime.now().toUtc().toIso8601String(),
          'approved_by': _client.auth.currentUser?.id,
        })
        .select(_columns)
        .limit(1);
    if (rows.isEmpty) {
      throw StateError('The target was not saved: no row came back.');
    }
    return _map(rows.first);
  }

  NutritionTarget _map(Map<String, dynamic> row) => NutritionTarget(
        id: row['id'] as String,
        energyKcal: (row['energy_kcal'] as num?)?.round() ?? 0,
        proteinG: (row['protein_g'] as num?)?.round() ?? 0,
        carbG: (row['carb_g'] as num?)?.round() ?? 0,
        fatG: (row['fat_g'] as num?)?.round() ?? 0,
        source: row['source'] as String? ?? 'suggested',
        approvedAt: row['approved_at'] == null
            ? null
            : DateTime.parse(row['approved_at'] as String).toLocal(),
        effectiveFrom: row['effective_from'] == null
            ? null
            : DateTime.parse(row['effective_from'] as String),
      );
}
