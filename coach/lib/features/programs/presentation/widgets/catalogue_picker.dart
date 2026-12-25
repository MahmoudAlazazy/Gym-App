import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../core/error/coach_error_text.dart';
import '../../../../core/network/api_config.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../catalogue/data/catalogue_repository.dart';
import '../../../catalogue/domain/catalogue_exercise.dart';

/// Picking exercises out of the API's catalogue, with the catalogue's own
/// pictures. It was the last 230 lines of the program screen; nothing about what
/// it draws changed when it moved.
class CataloguePicker extends StatefulWidget {
  const CataloguePicker({super.key, required this.repository});

  final CatalogueRepository repository;

  @override
  State<CataloguePicker> createState() => CataloguePickerState();
}

class CataloguePickerState extends State<CataloguePicker> {
  final _search = TextEditingController();
  final Set<String> _selected = {};
  final Map<String, CatalogueExercise> _chosen = {};
  Timer? _debounce;
  List<CatalogueExercise> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page =
          await widget.repository.loadExercises(query: _search.text, limit: 60);
      if (!mounted) return;
      setState(() {
        _items = page.items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        // The catalogue did not load: say that, not what the socket said.
        if (kDebugMode) debugPrint('catalogue load failed: $error');
        _error = coachErrorText(AppLocalizations.of(context), error);
      });
    }
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 320), _load);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.82,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                    color: const Color(0x33FFFFFF),
                    borderRadius: BorderRadius.circular(4))),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  Expanded(
                      child: Text(l.newProgramPickerTitle,
                          style: AppTypography.title.copyWith(fontSize: 16))),
                  GestureDetector(
                    onTap: () =>
                        Navigator.of(context).pop(_chosen.values.toList()),
                    behavior: HitTestBehavior.opaque,
                    child: Text(
                      l.newProgramDone,
                      style: AppTypography.caption.copyWith(
                          fontSize: 12,
                          color: AppColors.red,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TextField(
                controller: _search,
                onChanged: _onSearch,
                style: AppTypography.caption.copyWith(fontSize: 12.5),
                decoration: InputDecoration(
                  hintText: l.newProgramSearch,
                  isDense: true,
                  prefixIcon: const Icon(Icons.search_rounded,
                      size: 18, color: AppColors.textDim),
                  filled: true,
                  fillColor: const Color(0xFF151515),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.red))
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: ScriptText(_error!,
                                textAlign: TextAlign.center,
                                style: AppTypography.caption
                                    .copyWith(fontSize: 12)),
                          ),
                        )
                      : _items.isEmpty
                          ? Center(
                              child: ScriptText(l.newProgramNoMatches,
                                  style: AppTypography.caption
                                      .copyWith(fontSize: 12)),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              itemCount: _items.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 6),
                              itemBuilder: (context, index) {
                                final exercise = _items[index];
                                final picked = _selected.contains(exercise.id);
                                return GestureDetector(
                                  onTap: () => setState(() {
                                    if (picked) {
                                      _selected.remove(exercise.id);
                                      _chosen.remove(exercise.id);
                                    } else {
                                      _selected.add(exercise.id);
                                      _chosen[exercise.id] = exercise;
                                    }
                                  }),
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: picked
                                          ? const Color(0x1AE6171F)
                                          : const Color(0xFF141414),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: picked
                                              ? const Color(0x66E6171F)
                                              : const Color(0x14FFFFFF)),
                                    ),
                                    child: Row(
                                      children: [
                                        CatalogueThumb(
                                            path: exercise.mediaPath, size: 42),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                exercise.nameIn(arabic),
                                                maxLines: 2,
                                                style: AppTypography.caption
                                                    .copyWith(
                                                        fontSize: 12,
                                                        color: AppColors
                                                            .textPrimary),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                [
                                                  exercise.bodyPartIn(arabic),
                                                  exercise.equipmentIn(arabic),
                                                ]
                                                    .whereType<String>()
                                                    .join(' · '),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.caption
                                                    .copyWith(
                                                        fontSize: 10,
                                                        color:
                                                            AppColors.textDim),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(
                                          picked
                                              ? Icons.check_circle_rounded
                                              : Icons
                                                  .add_circle_outline_rounded,
                                          size: 20,
                                          color: picked
                                              ? AppColors.red
                                              : AppColors.textDim,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The catalogue's picture for an exercise, or an empty tile when the catalogue
/// holds none. A borrowed photo would be a different exercise.
class CatalogueThumb extends StatelessWidget {
  const CatalogueThumb({super.key, required this.path, required this.size});

  final String? path;
  final double size;

  @override
  Widget build(BuildContext context) {
    final value = path;
    return ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(
        width: size,
        height: size,
        child: value == null || value.isEmpty
            ? Container(
                color: AppColors.surfaceAlt,
                child: const Icon(Icons.image_not_supported_outlined,
                    size: 14, color: AppColors.textDim),
              )
            : CachedNetworkImage(
                imageUrl: '${ApiConfig.normalizedBaseUrl}$value',
                fit: BoxFit.cover,
                memCacheWidth:
                    (size * MediaQuery.of(context).devicePixelRatio).round(),
                placeholder: (context, url) => Container(color: AppColors.surfaceAlt),
                errorWidget: (context, url, error) => Container(
                  color: AppColors.surfaceAlt,
                  child: const Icon(Icons.image_not_supported_outlined,
                      size: 14, color: AppColors.textDim),
                ),
              ),
      ),
    );
  }
}

/// Search the catalogue and pick the exercises for one day.
