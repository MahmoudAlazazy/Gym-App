import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/observability/app_log.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/app_chip.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../clients/di/clients_module.dart';
import '../../../clients/presentation/clients_cubit.dart';
import '../../data/assignments_repository.dart';
import '../../di/sessions_module.dart';
import '../sessions_cubit.dart';
import '../assign_sheet_cubit.dart';

/// The sheet that hands a session to a client on a day.
///
/// What the coach is choosing is [AssignSheetCubit]'s; the sheet draws it and
/// picks the date, which is the one thing that needs the platform's dialog.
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
  AssignSheetCubit? _cubit;
  bool _wired = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_wired) return;
    _wired = true;
    // Both lists come from the features that own them.
    _cubit = AssignSheetCubit(
      clients: clientsContainer<ClientsCubit>(),
      sessions: sessionsContainer<SessionsCubit>(),
      assignments: sessionsContainer<AssignmentsRepository>(),
      preselectedClientId: widget.clientId,
    )..load();
  }

  @override
  void dispose() {
    _cubit?.close();
    super.dispose();
  }

  Future<void> _pickDate(AssignSheetCubit cubit) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: cubit.state.date ?? AppClock.now(),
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
    if (picked != null) cubit.setDate(picked);
  }

  Future<void> _assign(AssignSheetCubit cubit) async {
    final l = AppLocalizations.of(context);
    final assigned = await cubit.assign();
    if (!mounted) return;
    if (assigned) {
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: ScriptText(l.assignDone)));
      return;
    }
    AppLog.warn('assign_sheet', cubit.state.failure ?? 'assign failed', null);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: ScriptText(l.assignFailed)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cubit = _cubit;
    if (cubit == null) return const SizedBox.shrink();
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return BlocProvider<AssignSheetCubit>.value(
      value: cubit,
      child: BlocBuilder<AssignSheetCubit, AssignSheetState>(
        builder: (context, state) => Padding(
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
                      style: AppTypography.screenTitleFor(
                              Directionality.of(context))
                          .copyWith(fontSize: 22)),
                  const SizedBox(height: 16),
                  if (state.loading)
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
                  else if (state.failure != null && state.clients.isEmpty)
                    LoadErrorState(
                      title: l.loadErrorTitle,
                      message: l.loadErrorBody,
                      retryLabel: l.retry,
                      onRetry: cubit.load,
                    )
                  else if (state.clients.isEmpty)
                    ScriptText(l.noClientsToAssign,
                        style: AppTypography.subtitle
                            .copyWith(fontSize: 13, height: 1.5))
                  else if (state.sessions.isEmpty)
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
                        for (final client in state.clients)
                          AppChip(
                            label: client.name.isEmpty
                                ? l.clientNoName
                                : client.name,
                            selected: state.clientId == client.id,
                            onTap: () => cubit.selectClient(client.id),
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
                        for (final session in state.sessions)
                          AppChip(
                            label: session.title,
                            selected: state.sessionId == session.id,
                            onTap: () => cubit.selectSession(session.id),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _label(l.pickDate),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => _pickDate(cubit),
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
                                '${DateLabels.day(l, state.date ?? AppClock.now())} · '
                                '${DateLabels.short(l, state.date ?? AppClock.now())}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.label
                                    .copyWith(fontSize: 13.5),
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
                      onPressed: state.saving ? null : () => _assign(cubit),
                    ),
                  ],
                ],
              ),
            ),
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
