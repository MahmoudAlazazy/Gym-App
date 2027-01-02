// The exercise picker, which is the library.
//
// It used to be its own sheet: its own search, its own rows, one page of five
// hundred and no way past it. The library grid draws the same card, the same
// chips and the same two sheets, and now pages through the whole catalogue, so
// the picker opens it in picking mode: a tap ticks a card, Done hands the ids
// back. One screen for browsing exercises and for picking them.

import 'package:flutter/material.dart';

import '../../../../features/catalogue/domain/usecases/browse_catalogue.dart';
import '../../../../features/catalogue/presentation/screens/exercise_picker_screen.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';

class CataloguePickerHost extends StatelessWidget {
  const CataloguePickerHost({
    super.key,
    required this.browse,
    this.onDone,
    this.initiallySelected = const <String>{},
  });

  final BrowseCatalogue? browse;
  final void Function(Set<String> picked)? onDone;

  /// The ids already ticked when the sheet opens.
  final Set<String> initiallySelected;

  @override
  Widget build(BuildContext context) {
    final read = browse;
    if (read == null) {
      // No catalogue to read, which is a build with no API. Say so, in the words
      // this sheet has always used.
      final l = AppLocalizations.of(context);
      return Column(
        children: [
          Material(
            color: AppColors.surface,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Text(
                l.catalogueReadFailed,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
          ),
        ],
      );
    }
    // His layout for the picker: a list, not the library grid. The library tab
    // keeps the grid; this screen is the picker only.
    return ExercisePickerScreen(
      browse: read,
      initiallySelected: initiallySelected,
      onDone: onDone,
    );
  }
}
