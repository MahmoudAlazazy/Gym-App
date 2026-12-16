// The exercise picker with the catalogue behind it.
//
// The picker takes a list of exercises and an optional live search. The
// catalogue's search use case is a different type, so this host asks the
// catalogue for the first page and hands the picker the rows: the picker then
// filters them itself, which is the mode it already supports. No browse source
// means the empty demo list, exactly as before.

import 'package:flutter/material.dart';

import '../../../../features/catalogue/domain/entities/catalogue_exercise.dart';
import '../../../../features/catalogue/domain/usecases/browse_catalogue.dart';
import '../../../../features/workouts/presentation/screens/exercise_picker_screen.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';

class CataloguePickerHost extends StatefulWidget {
  const CataloguePickerHost({
    super.key,
    required this.browse,
    this.onDone,
    this.limit = 500,
  });

  final BrowseCatalogue? browse;
  final void Function(Set<String> picked)? onDone;

  /// How much of the catalogue the picker holds before it filters: the search
  /// field and the two dropdowns work on these rows, so the page is generous.
  final int limit;

  @override
  State<CataloguePickerHost> createState() => _CataloguePickerHostState();
}

class _CataloguePickerHostState extends State<CataloguePickerHost> {
  List<CatalogueExercise> _rows = const [];
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final browse = widget.browse;
    if (browse == null) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final rows = await browse(limit: widget.limit);
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
        _failed = rows.isEmpty;
      });
    } catch (_) {
      // A failed read is said out loud and can be tried again: an empty list
      // that pretends the catalogue has nothing in it is a lie.
      if (mounted) setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final picker = ExercisePickerScreen(exercises: _rows, onDone: widget.onDone);
    if (!_failed && !_loading) return picker;
    final l = AppLocalizations.of(context);
    return Column(
      children: [
        Material(
          color: AppColors.surface,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _loading ? l.catalogueLoading : l.catalogueReadFailed,
                    style: AppTypography.caption
                        .copyWith(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
                if (!_loading)
                  TextButton(
                    onPressed: _load,
                    child: Text(l.retry,
                        style: AppTypography.label
                            .copyWith(fontSize: 13, color: AppColors.red)),
                  ),
              ],
            ),
          ),
        ),
        Expanded(child: picker),
      ],
    );
  }
}
