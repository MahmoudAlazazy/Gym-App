import 'package:flutter/material.dart';

import '../../../../features/catalogue/domain/entities/catalogue_exercise.dart';
import '../../../../features/catalogue/domain/usecases/browse_catalogue.dart';
import '../../../../features/workouts/presentation/screens/exercise_picker_screen.dart';

/// The exercise picker with the catalogue behind it.
///
/// The picker takes a list of exercises and an optional live search. The
/// catalogue's search use case is a different type, so this host asks the
/// catalogue for the first page and hands the picker the rows: the picker then
/// filters them itself, which is the mode it already supports. No browse source
/// means the empty demo list, exactly as before.
class CataloguePickerHost extends StatefulWidget {
  const CataloguePickerHost({super.key, required this.browse, this.onDone});

  final BrowseCatalogue? browse;
  final void Function(Set<String> picked)? onDone;

  @override
  State<CataloguePickerHost> createState() => _CataloguePickerHostState();
}

class _CataloguePickerHostState extends State<CataloguePickerHost> {
  List<CatalogueExercise> _rows = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final browse = widget.browse;
    if (browse == null) return;
    try {
      final rows = await browse(limit: 100);
      if (!mounted) return;
      setState(() => _rows = rows);
    } catch (_) {
      // An empty picker beats a picker that lies about the catalogue.
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return ExercisePickerScreen(exercises: _rows, onDone: widget.onDone);
  }
}
