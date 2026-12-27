import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../frosted_picker_cubits.dart';
import 'frosted_overlay.dart';

/// The list of countries the phone field picks from, in a frosted sheet.
class RegistrationCountrySheet extends StatefulWidget {
  const RegistrationCountrySheet({required this.countries, this.selected});

  /// Stored value and the word for it in the current language.
  final List<(String, String)> countries;
  final String? selected;

  @override
  State<RegistrationCountrySheet> createState() => RegistrationCountrySheetState();
}

class RegistrationCountrySheetState extends State<RegistrationCountrySheet> {
  final _query = TextEditingController();
  final CountrySearchCubit _search = CountrySearchCubit();

  @override
  void dispose() {
    _query.dispose();
    _search.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CountrySearchCubit, CountrySearchState>(
      bloc: _search,
      builder: (context, search) => _sheet(context, search),
    );
  }

  Widget _sheet(BuildContext context, CountrySearchState search) {
    final t = AppLocalizations.of(context);
    final q = search.needle;
    final shown = q.isEmpty
        ? widget.countries
        : widget.countries
            .where((c) => c.$2.toLowerCase().contains(q) || c.$1.toLowerCase().contains(q))
            .toList();

    return FrostedPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(t.chooseCountry,
                      style: AppTypography.sectionTitle.copyWith(fontSize: 15)),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  behavior: HitTestBehavior.opaque,
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(Icons.close, size: 18, color: AppColors.textDim),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceSunken,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.surfaceRaised),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, size: 17, color: AppColors.textMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _query,
                      onChanged: _search.search,
                      style: AppTypography.bodyText.copyWith(fontSize: 14),
                      cursorColor: AppColors.red,
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: t.searchCountries,
                        hintStyle:
                            const TextStyle(color: AppColors.placeholder, fontSize: 13.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: shown.length,
              itemBuilder: (context, i) {
                final (value, label) = shown[i];
                final selected = value == widget.selected;
                return InkWell(
                  onTap: () => Navigator.of(context).pop(value),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(label,
                              style: AppTypography.bodyText.copyWith(
                                  fontSize: 14,
                                  color: selected
                                      ? AppColors.red
                                      : AppColors.textPrimary)),
                        ),
                        if (selected)
                          const Icon(Icons.check, size: 16, color: AppColors.red),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
