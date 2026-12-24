import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/ui/widgets/remote_photo.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/services/document_picker.dart';
import '../../../../core/services/media_shrink.dart';
import '../../../../core/services/video_picker.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../domain/entities/coach_meal.dart';
import '../../domain/entities/meal_check_in_draft.dart';
import '../../domain/entities/meal_entry.dart';

/// The client's send screen, built to his reference: back arrow, MEAL CHECK-IN,
/// the coach he is sending to, the photo card with Retake and the camera button,
/// the meal-type chips, a notes field, and the red send button.
///
/// No stock photography ships with the app, so with no photo the card is an
/// empty frame that says what to do rather than a picture that is not his.
class MealCheckInScreen extends StatefulWidget {
  const MealCheckInScreen({
    super.key,
    this.coachName,
    this.coachAvatarUrl,
    this.initialSlot = MealSlot.lunch,
    this.initialNote,
    this.photoBytes,
    this.onPickPhoto,
    this.picker = const DocumentPicker(),
    this.onSend,
    this.library = const [],
  });

  final String? coachName;
  final String? coachAvatarUrl;
  final MealSlot initialSlot;
  final String? initialNote;
  final Uint8List? photoBytes;
  final VoidCallback? onPickPhoto;

  /// The camera and the library, as the screen itself uses them: the photo has
  /// to land on this page, so the page is what asks for it.
  final DocumentPicker picker;

  /// His coach's meal library. Picking one fills the name and the calories, and
  /// the client can still adjust both before sending.
  final List<CoachMeal> library;
  final void Function(MealCheckInDraft draft)? onSend;

  @override
  State<MealCheckInScreen> createState() => _MealCheckInScreenState();
}

class _MealCheckInScreenState extends State<MealCheckInScreen> {
  /// The photo he just took or chose, on top of any handed in with the route.
  Uint8List? _photo;

  Uint8List? get _bytes => _photo ?? widget.photoBytes;

  /// Opens the phone's own chooser and puts what came back in the frame.
  Future<void> _pickPhoto() async {
    widget.onPickPhoto?.call();
    try {
      final picked = await widget.picker.pick();
      if (!mounted || picked == null) return;
      // A plate does not need five megabytes: the photo is resized and
      // re-encoded here, so the upload is the seconds he asked for.
      setState(() => _photo = MediaShrink.photo(picked.bytes));
    } on AppPickerException catch (e) {
      if (!mounted) return;
      setState(() => _photoError = e.code);
    }
  }

  /// What the chooser said when it refused a file, so the screen can say it.
  String? _photoError;

  late MealSlot _slot = widget.initialSlot;
  late final _note = TextEditingController(text: widget.initialNote ?? '');
  final _calories = TextEditingController();
  CoachMeal? _picked;

  @override
  void dispose() {
    _note.dispose();
    _calories.dispose();
    super.dispose();
  }

  void _pickFromLibrary(CoachMeal meal) {
    setState(() {
      _picked = meal;
      _calories.text = meal.kcal.round().toString();
      if (_note.text.trim().isEmpty) _note.text = meal.displayName;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.arrow_forward_ios
                          : Icons.arrow_back_ios_new,
                      size: 18,
                    ),
                    color: AppColors.textPrimary,
                  ),
                  Expanded(
                    child: Text(t.mealCheckIn,
                        textAlign: TextAlign.center,
                        style: AppTypography.screenTitleUpright
                            .copyWith(fontSize: 17)),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            if (widget.coachName != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                child: Row(
                  children: [
                    _avatar(),
                    const SizedBox(width: 10),
                    Text('${t.coachPrefix} ${widget.coachName}',
                        style: AppTypography.subtitle.copyWith(
                            fontSize: 13.5, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _photoCard(t),
                          if (_photoError != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6, left: 4),
                              child: Text(_photoError!,
                                  style: AppTypography.caption.copyWith(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary)),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(t.mealType,
                          style: AppTypography.subtitle.copyWith(
                              fontSize: 12.5, color: AppColors.textDim)),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: [
                          for (final slot in MealSlot.values) ...[
                            _chip(t, slot),
                            if (slot != MealSlot.values.last)
                              const SizedBox(width: 10),
                          ],
                        ],
                      ),
                    ),
                    if (widget.library.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(t.fromCoachLibrary,
                            style: AppTypography.subtitle.copyWith(
                                fontSize: 12.5, color: AppColors.textDim)),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: widget.library.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, i) {
                            final meal = widget.library[i];
                            final selected = _picked?.id == meal.id;
                            return GestureDetector(
                              onTap: () => _pickFromLibrary(meal),
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.redDeep
                                      : AppColors.field,
                                  borderRadius: BorderRadius.circular(19),
                                  border: Border.all(
                                      color: selected
                                          ? AppColors.red
                                          : AppColors.hairline),
                                ),
                                child: Text(
                                    '${meal.displayName} · ${meal.kcal.round()}',
                                    style: AppTypography.label
                                        .copyWith(fontSize: 12.5)),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                        decoration: BoxDecoration(
                          color: AppColors.field,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.hairline),
                        ),
                        child: Row(
                          children: [
                            Text(t.caloriesLabel,
                                style: AppTypography.caption.copyWith(
                                    fontSize: 11.5, color: AppColors.textDim)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _calories,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.end,
                                style: AppTypography.bodyText
                                    .copyWith(fontSize: 15),
                                cursorColor: AppColors.red,
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  hintText: t.caloriesHint,
                                  hintStyle: const TextStyle(
                                      color: AppColors.placeholder,
                                      fontSize: 13.5),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(t.kcalUnit,
                                style: AppTypography.caption.copyWith(
                                    fontSize: 11.5, color: AppColors.textDim)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                        decoration: BoxDecoration(
                          color: AppColors.field,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.hairline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.notes,
                                style: AppTypography.caption.copyWith(
                                    fontSize: 11.5, color: AppColors.textDim)),
                            TextField(
                              controller: _note,
                              style:
                                  AppTypography.bodyText.copyWith(fontSize: 14),
                              cursorColor: AppColors.red,
                              maxLines: 2,
                              decoration: InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                hintText: t.notesHint,
                                hintStyle: const TextStyle(
                                    color: AppColors.placeholder,
                                    fontSize: 13.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Room for the button and its margin, so the last field can
                    // scroll clear of it instead of ending under it.
                    const SizedBox(height: 84),
                  ],
                ),
              ),
            ),
            // The badge and the button sit on their own surface with a hairline
            // above them, so the scrolling area ends on a boundary and the
            // badge never reads as sitting on top of the notes field.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: 10),
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(top: BorderSide(color: AppColors.hairline)),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: SizedBox(
                      height: 54,
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: widget.onSend == null
                            ? null
                            : () {
                                final raw = _calories.text.trim();
                                final calories = int.tryParse(raw);
                                // A box that says "about 600" used to send no
                                // calories at all and the check-in went out
                                // looking like a meal with none. Say so instead.
                                if (raw.isNotEmpty && calories == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(t.mealCaloriesInvalid),
                                      backgroundColor: AppColors.surfaceCard,
                                    ),
                                  );
                                  return;
                                }
                                widget.onSend!(MealCheckInDraft(
                                  slot: _slot,
                                  note: _note.text,
                                  calories: calories,
                                  photoBytes: _bytes,
                                  libraryMealId: _picked?.id,
                                  mealName: _picked?.displayName,
                                ));
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.red,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: AppColors.redDeep,
                          disabledForegroundColor: Colors.white70,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: Text(t.sendMealToCoach,
                            style: AppTypography.button.copyWith(fontSize: 16)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatar() {
    final url = widget.coachAvatarUrl;
    return Container(
      width: 30,
      height: 30,
      decoration: const BoxDecoration(
          color: AppColors.surfaceAlt, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      child: url == null
          ? const Icon(Icons.person, size: 18, color: AppColors.textDim)
          : RemotePhoto(url, fit: BoxFit.cover),
    );
  }

  Widget _photoCard(AppLocalizations t) {
    final bytes = _bytes;
    // A short phone gets a shorter card, so the fields below it still fit on
    // screen instead of ending under the send button.
    final short = MediaQuery.of(context).size.height < 780;
    return Container(
      height: short ? 148 : 232,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.hairlineStrong),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (bytes != null)
              Image.memory(bytes, fit: BoxFit.cover)
            else
              ColoredBox(
                color: AppColors.surfaceAlt,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // On a short card the illustration would sit half behind the
                    // photo pill, so the card carries the pill alone rather than
                    // a glyph that looks broken.
                    if (!short) ...[
                      const Icon(Icons.restaurant_outlined,
                          size: 30, color: AppColors.textDim),
                      const SizedBox(height: 8),
                      Text(t.addPhotoPrompt,
                          style: AppTypography.subtitle.copyWith(fontSize: 13)),
                    ],
                  ],
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 14,
              child: Center(
                child: GestureDetector(
                  onTap: _pickPhoto,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: BoxDecoration(
                      color: const Color(0xD91C1C1C),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.hairlineStrong),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.photo_camera_outlined,
                            size: 16, color: Colors.white),
                        const SizedBox(width: 7),
                        Text(bytes == null ? t.addPhoto : t.retake,
                            style: AppTypography.label.copyWith(fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 12,
              bottom: 10,
              child: GestureDetector(
                onTap: _pickPhoto,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                      color: AppColors.red, shape: BoxShape.circle),
                  child: const Icon(Icons.photo_camera,
                      size: 22, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(AppLocalizations t, MealSlot slot) {
    final active = slot == _slot;
    return GestureDetector(
      onTap: () => setState(() => _slot = slot),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.red : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: active ? AppColors.red : AppColors.hairlineStrong),
        ),
        child: Text(_slotName(t, slot),
            style: AppTypography.bodyText.copyWith(
                fontSize: 13.5,
                color: active ? Colors.white : AppColors.textSecondary)),
      ),
    );
  }

  String _slotName(AppLocalizations t, MealSlot slot) {
    switch (slot) {
      case MealSlot.breakfast:
        return t.slotBreakfast;
      case MealSlot.lunch:
        return t.slotLunch;
      case MealSlot.dinner:
        return t.slotDinner;
      case MealSlot.snack:
        return t.slotSnack;
    }
  }
}
