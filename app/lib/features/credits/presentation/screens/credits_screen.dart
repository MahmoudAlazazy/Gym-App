import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../domain/entities/exercise_attribution.dart';

/// Licences and attribution. The rows come from
/// `public.exercise_catalogue.source_attribution`, so whatever licence the data
/// carries shows up here without a code change. A source with no notice is
/// listed as missing one rather than quietly dropped.
class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key, this.attributions = const []});

  final List<ExerciseAttribution> attributions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(AppLocalizations.of(context).creditsTitle,
            style: AppTypography.title.copyWith(fontSize: 18)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(AppLocalizations.of(context).exerciseData, style: AppTypography.sectionTitle),
          const SizedBox(height: 8),
          for (final a in attributions) _AttributionRow(attribution: a),
          if (attributions.isEmpty)
            Text(AppLocalizations.of(context).noThirdPartyData,
                style: AppTypography.subtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 24),
          Text(AppLocalizations.of(context).mediaTitle, style: AppTypography.sectionTitle),
          const SizedBox(height: 8),
          Text(
            'Exercise clips are uploaded by coaches and hosted in our own storage. '
            'No third-party exercise media is redistributed in this app.',
            style: AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 24),
          Text(AppLocalizations.of(context).openSource, style: AppTypography.sectionTitle),
          const SizedBox(height: 8),
          Text(AppLocalizations.of(context).openSourceBody,
              style: AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5)),
        ],
      ),
    );
  }
}

class _AttributionRow extends StatelessWidget {
  const _AttributionRow({required this.attribution});

  final ExerciseAttribution attribution;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(attribution.source,
                    style: AppTypography.label.copyWith(fontSize: 14)),
              ),
              Text(attribution.licence,
                  style: AppTypography.subtitle.copyWith(fontSize: 12)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            attribution.noticeMissing
                ? 'No attribution notice recorded for this source.'
                : attribution.notice!,
            style: AppTypography.subtitle.copyWith(fontSize: 12, height: 1.45),
          ),
        ],
      ),
    );
  }
}
