import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/calendar_grid.dart';
import '../frosted_picker_cubits.dart';
import 'frosted_overlay.dart';

/// Our own date picker, on the frosted panel instead of a Material dialog.
///
/// A month calendar with the app's own red confirm action. There is no dim
/// black barrier and no Material dialog chrome; the blur behind it comes from
/// [showFrosted].
Future<DateTime?> showFrostedDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  required String title,
}) {
  return showFrosted<DateTime>(
    context: context,
    builder: (_) => FrostedDatePicker(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      title: title,
    ),
  );
}

class FrostedDatePicker extends StatefulWidget {
  const FrostedDatePicker({
    super.key,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.title,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final String title;

  @override
  State<FrostedDatePicker> createState() => _FrostedDatePickerState();
}

class _FrostedDatePickerState extends State<FrostedDatePicker> {
  late final FrostedDateCubit _cubit = FrostedDateCubit(widget.initialDate);
  DateTime get _selected => _cubit.state.selected;
  DateTime get _month => _cubit.state.month;

  bool get _canGoBack => _month.isAfter(DateTime(widget.firstDate.year, widget.firstDate.month));
  bool get _canGoForward => _month.isBefore(DateTime(widget.lastDate.year, widget.lastDate.month));

  void _shift(int months) => _cubit.shift(months);

  bool get _canGoBackYear => _month.year > widget.firstDate.year;
  bool get _canGoForwardYear => _month.year < widget.lastDate.year;

  bool _enabled(DateTime d) =>
      !d.isBefore(DateTime(widget.firstDate.year, widget.firstDate.month, widget.firstDate.day)) &&
      !d.isAfter(DateTime(widget.lastDate.year, widget.lastDate.month, widget.lastDate.day));

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FrostedDateCubit, FrostedDateState>(
      bloc: _cubit,
      builder: (context, _) => _calendar(context),
    );
  }

  Widget _calendar(BuildContext context) {
    final t = AppLocalizations.of(context);
    final loc = MaterialLocalizations.of(context);
    final daysInMonth = DateUtils.getDaysInMonth(_month.year, _month.month);
    final lead = calendarLeadOffset(_month, loc.firstDayOfWeekIndex);
    final today = DateTime.now();

    return FrostedPanel(
      width: 330,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: ScriptText(widget.title,
                      style: AppTypography.sectionTitle.copyWith(fontSize: 15)),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  behavior: HitTestBehavior.opaque,
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.close, size: 18, color: AppColors.textDim),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _nav(Icons.keyboard_double_arrow_left, _canGoBackYear, () => _shift(-12)),
                _nav(Icons.chevron_left, _canGoBack, () => _shift(-1)),
                Expanded(
                  child: Text(loc.formatMonthYear(_month),
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyText
                          .copyWith(fontSize: 14, color: AppColors.textPrimary)),
                ),
                _nav(Icons.chevron_right, _canGoForward, () => _shift(1)),
                _nav(Icons.keyboard_double_arrow_right, _canGoForwardYear, () => _shift(12)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Center(
                      child: Text(
                        loc.narrowWeekdays[(loc.firstDayOfWeekIndex + i) % 7],
                        style: AppTypography.caption
                            .copyWith(fontSize: 11, color: AppColors.textDim),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1,
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
              children: [
                for (var i = 0; i < lead; i++) const SizedBox.shrink(),
                for (var d = 1; d <= daysInMonth; d++)
                  _day(DateTime(_month.year, _month.month, d), today),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 48,
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_selected),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.red,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(t.confirmAction,
                    style: AppTypography.button.copyWith(fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nav(IconData icon, bool enabled, VoidCallback onTap) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: AppColors.surfaceRaised),
        ),
        child: Icon(icon,
            size: 18, color: enabled ? AppColors.textPrimary : AppColors.borderSoft),
      ),
    );
  }

  Widget _day(DateTime date, DateTime today) {
    final selected = DateUtils.isSameDay(date, _selected);
    final isToday = DateUtils.isSameDay(date, today);
    final enabled = _enabled(date);
    return GestureDetector(
      onTap: enabled ? () => _cubit.select(date) : null,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.red : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Text(
            '${date.day}',
            style: AppTypography.bodyText.copyWith(
              fontSize: 13,
              color: selected
                  ? Colors.white
                  : !enabled
                      ? AppColors.borderSoft
                      : isToday
                          ? AppColors.red
                          : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}
