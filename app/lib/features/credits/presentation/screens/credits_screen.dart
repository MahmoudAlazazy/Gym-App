import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../domain/entities/exercise_attribution.dart';
import '../../domain/usecases/load_attributions.dart';

/// Licences and attribution. The rows come from
/// `public.exercise_catalogue.source_attribution`, so whatever licence the data
/// carries shows up here without a code change. A source with no notice is
/// listed as missing one rather than quietly dropped.
class CreditsScreen extends StatefulWidget {
  const CreditsScreen({super.key, this.attributions = const [], this.load});

  final List<ExerciseAttribution> attributions;

  /// Reads the licences from the server. Null in a build with no API, and then
  /// the screen lists whatever it was handed.
  final LoadAttributions? load;

  @override
  State<CreditsScreen> createState() => _CreditsScreenState();
}

class _CreditsScreenState extends State<CreditsScreen> {
  List<ExerciseAttribution>? _loaded;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final load = widget.load;
    if (load != null) _read(load);
  }

  Future<void> _read(LoadAttributions load) async {
    setState(() => _failed = false);
    try {
      final rows = await load();
      if (mounted) setState(() => _loaded = rows);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final attributions = _loaded ?? widget.attributions;
    final loading = widget.load != null && _loaded == null && !_failed;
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
          Text(AppLocalizations.of(context).exerciseData,
              style: AppTypography.sectionTitle),
          const SizedBox(height: 8),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_failed)
            Text(l.loadErrorBody,
                style: AppTypography.subtitle.copyWith(fontSize: 13))
          else ...[
            for (final a in attributions) _AttributionRow(attribution: a),
            if (attributions.isEmpty)
              Text(l.noThirdPartyData,
                  style: AppTypography.subtitle.copyWith(fontSize: 13)),
          ],
          const SizedBox(height: 24),
          Text(AppLocalizations.of(context).mediaTitle,
              style: AppTypography.sectionTitle),
          const SizedBox(height: 8),
          Text(AppLocalizations.of(context).creditsIntro,
              style:
                  AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5)),
          const SizedBox(height: 24),
          Text(AppLocalizations.of(context).openSource,
              style: AppTypography.sectionTitle),
          const SizedBox(height: 8),
          Text(AppLocalizations.of(context).openSourceBody,
              style:
                  AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5)),
        ],
      ),
    );
  }
}

/// The notice in its own direction: Latin notices read left to right inside an
/// Arabic page, and an Arabic notice keeps the page's direction.
Widget _notice(ExerciseAttribution attribution) {
  final text = attribution.noticeMissing
      ? 'No attribution notice recorded for this source.'
      : attribution.notice!;
  final latin = RegExp(r'[A-Za-z]').hasMatch(text);
  final child = Text(
    text,
    style: AppTypography.subtitle.copyWith(fontSize: 12, height: 1.45),
  );
  return latin
      ? Directionality(textDirection: TextDirection.ltr, child: child)
      : child;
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
          // A licence notice is Latin text. In an Arabic page the bidi
          // algorithm otherwise moves its full stop to the front of the line,
          // so the notice is laid out in its own direction.
          _notice(attribution),
        ],
      ),
    );
  }
}
