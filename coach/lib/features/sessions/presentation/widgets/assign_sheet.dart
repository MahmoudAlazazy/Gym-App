import 'package:flutter/material.dart';

import '../../../clients/di/clients_module.dart';
import '../../../clients/presentation/clients_cubit.dart';
import '../../data/assignments_repository.dart';
import '../../di/sessions_module.dart';
import '../sessions_cubit.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/app_chip.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../clients/domain/coach_client.dart';
import '../../domain/coach_session.dart';
import '../../../../core/observability/app_log.dart';

/// Puts one of the coach's sessions on a client's calendar.
///
/// It reads the clients and the sessions from the same repositories the rest of
/// the app uses, so what it offers is what actually exists: a coach with no
/// session built is told to build one instead of being shown an empty picker.
class AssignSheet extends StatefulWidget {
  const AssignSheet({super.key, this.clientId});

  /// Preselected when the sheet is opened from a client's own screen.
  final String? clientId;

  static Future<bool?> show(BuildContext context, {String? clientId}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheet,
      builder: (_) => AssignSheet(clientId: clientId),
    );
  }

  @override
  State<AssignSheet> createState() => _AssignSheetState();
}

class _AssignSheetState extends State<AssignSheet> {
  List<CoachClient> _clients = const [];
  List<CoachSession> _sessions = const [];
  String? _clientId;
  String? _sessionId;
  DateTime _date = AppClock.now();
  bool _loading = true;
  bool _saving = false;
  Object? _failure;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loading) return;
    _load();
  }

  Future<void> _load() async {
    try {
      // Both lists come from the features that own them.
      final clientsCubit = clientsContainer<ClientsCubit>();
      final sessionsCubit = sessionsContainer<SessionsCubit>();
      await clientsCubit.load();
      await sessionsCubit.load();
      final clients = clientsCubit.clients;
      final sessions = sessionsCubit.sessions;
      if (!mounted) return;
      setState(() {
        _clients = clients;
        _sessions = sessions;
        _clientId =
            widget.clientId ?? (clients.isNotEmpty ? clients.first.id : null);
        _sessionId = sessions.isNotEmpty ? sessions.first.id : null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _failure = error;
        _loading = false;
      });
    }
  }

  Future<void> _assign() async {
    final l = AppLocalizations.of(context);
    final clientId = _clientId;
    final sessionId = _sessionId;
    if (clientId == null || sessionId == null) return;
    setState(() => _saving = true);
    try {
      await sessionsContainer<AssignmentsRepository>().assign(
            clientId: clientId,
            workoutId: sessionId,
            date: _date,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: ScriptText(l.assignDone)));
    } catch (error, stack) {
      AppLog.warn('assign_sheet', error, stack);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: ScriptText(l.assignFailed)));
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: AppClock.now().subtract(const Duration(days: 1)),
      lastDate: AppClock.now().add(const Duration(days: 120)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.red,
            surface: AppColors.sheet,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.hairlineStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ScriptText(l.assignTitle,
                  style:
                      AppTypography.screenTitleFor(Directionality.of(context))
                          .copyWith(fontSize: 22)),
              const SizedBox(height: 16),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.red),
                    ),
                  ),
                )
              else if (_failure != null)
                LoadErrorState(
                  title: l.loadErrorTitle,
                  message: l.loadErrorBody,
                  retryLabel: l.retry,
                  onRetry: () {
                    setState(() {
                      _loading = true;
                      _failure = null;
                    });
                    _load();
                  },
                )
              else if (_clients.isEmpty)
                ScriptText(l.noClientsToAssign,
                    style: AppTypography.subtitle
                        .copyWith(fontSize: 13, height: 1.5))
              else if (_sessions.isEmpty)
                ScriptText(l.noSessionsToAssign,
                    style: AppTypography.subtitle
                        .copyWith(fontSize: 13, height: 1.5))
              else ...[
                _label(l.pickClient),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final client in _clients)
                      AppChip(
                        label:
                            client.name.isEmpty ? l.clientNoName : client.name,
                        selected: _clientId == client.id,
                        onTap: () => setState(() => _clientId = client.id),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _label(l.pickSession),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final session in _sessions)
                      AppChip(
                        label: session.title,
                        selected: _sessionId == session.id,
                        onTap: () => setState(() => _sessionId = session.id),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _label(l.pickDate),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _pickDate,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
                    decoration: BoxDecoration(
                      color: AppColors.field,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined,
                            size: 16, color: AppColors.textSecondary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ScriptText(
                            '${DateLabels.day(l, _date)} · ${DateLabels.short(l, _date)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.label.copyWith(fontSize: 13.5),
                          ),
                        ),
                        const Icon(Icons.expand_more,
                            size: 18, color: AppColors.textDim),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: l.assign,
                  onPressed: _saving ? null : _assign,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: AppTypography.label.copyWith(
            fontSize: 10.5, letterSpacing: 1, color: AppColors.textDim),
      );
}
