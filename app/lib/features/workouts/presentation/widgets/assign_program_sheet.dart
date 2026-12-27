import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';

/// Coach sends a program to a client: who, from when, with an optional note.
/// Sending is the coach's action; nothing here runs on the client's behalf.
class AssignProgramSheet extends StatefulWidget {
  const AssignProgramSheet({
    super.key,
    required this.clients,
    this.onSend,
    this.initialClientId,
    this.initialStart,
  });

  final List<({String id, String name})> clients;
  final void Function(String clientId, DateTime startDate, String note)? onSend;
  final String? initialClientId;

  /// The start date the sheet opens on. Null means today; tests pass a fixed
  /// date so a golden does not change at midnight.
  final DateTime? initialStart;

  @override
  State<AssignProgramSheet> createState() => _AssignProgramSheetState();
}

class _AssignProgramSheetState extends State<AssignProgramSheet> {
  late String? _clientId = widget.initialClientId;
  late DateTime _start = widget.initialStart ?? DateTime.now();
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 14, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.lineSoft,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          Text(AppLocalizations.of(context).assignToClientSheet,
              style: AppTypography.title.copyWith(fontSize: 18)),
          const SizedBox(height: 14),
          Text(AppLocalizations.of(context).clientWord,
              style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceDeep,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Column(
              children: [
                for (final c in widget.clients)
                  InkWell(
                    onTap: () => setState(() => _clientId = c.id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: ScriptText(c.name,
                                style:
                                    AppTypography.label.copyWith(fontSize: 14)),
                          ),
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _clientId == c.id
                                  ? AppColors.red
                                  : Colors.transparent,
                              border: Border.all(
                                  color: _clientId == c.id
                                      ? AppColors.red
                                      : AppColors.border,
                                  width: 1.5),
                            ),
                            child: _clientId == c.id
                                ? const Icon(Icons.check,
                                    size: 12, color: Colors.white)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(AppLocalizations.of(context).startDate,
              style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _start,
                firstDate: DateTime(2025),
                lastDate: DateTime(2030),
              );
              if (picked != null) setState(() => _start = picked);
            },
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.surfaceDeep,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 10),
                  Text('${_start.day}/${_start.month}/${_start.year}',
                      style: AppTypography.label.copyWith(fontSize: 13.5)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(AppLocalizations.of(context).noteToClient,
              style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceDeep,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.hairline),
            ),
            child: TextField(
              controller: _note,
              maxLines: 3,
              style: AppTypography.label.copyWith(fontSize: 13.5),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: AppLocalizations.of(context).noteToClientHint,
                hintStyle: AppTypography.subtitle.copyWith(fontSize: 12.5),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _clientId == null
                  ? null
                  : () => widget.onSend?.call(_clientId!, _start, _note.text),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.red,
                disabledBackgroundColor: AppColors.lineFaint,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(AppLocalizations.of(context).sendProgram,
                  style: AppTypography.label
                      .copyWith(fontSize: 14.5, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}
