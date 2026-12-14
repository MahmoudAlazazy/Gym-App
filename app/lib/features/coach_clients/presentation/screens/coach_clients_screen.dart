import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../domain/entities/coach_client.dart';
import '../coach_clients_controller.dart';

/// The coach's own clients. A client appears here while his subscription is
/// active, which is the same rule that lets the coach read his profile at all.
class CoachClientsScreen extends StatefulWidget {
  const CoachClientsScreen({super.key, this.controller, this.onOpen});

  final CoachClientsController? controller;
  final void Function(CoachClient client)? onOpen;

  @override
  State<CoachClientsScreen> createState() => _CoachClientsScreenState();
}

class _CoachClientsScreenState extends State<CoachClientsScreen> {
  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    if (controller != null && !controller.isDemo) {
      controller.load();
    }
  }

  List<CoachClient> get _clients => widget.controller?.clients ?? _demoClients;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null) return _body();
    return AnimatedBuilder(animation: controller, builder: (context, _) => _body());
  }

  Widget _body() {
    final clients = _clients;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 30, 12, 0),
              child: Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 8),
                  Text(AppLocalizations.of(context).myClients,
                      style: AppTypography.screenTitle.copyWith(fontSize: 26, height: 0.95)),
                  const Spacer(),
                  ScriptText(
                  '${clients.length}',
                    style: AppTypography.title.copyWith(fontSize: 18, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: clients.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(12, 24, 12, 0),
                      child: _emptyState(),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 18, 12, 20),
                      itemCount: clients.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _clientCard(context, clients[index]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _clientCard(BuildContext context, CoachClient client) {
    final name = client.fullName ?? AppLocalizations.of(context).clientNameFallback;
    return GestureDetector(
      onTap: () => widget.onOpen?.call(client),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            UserAvatar(name: name, photoUrl: client.avatarUrl, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The client's name is the one thing that must never be cut:
                  // it gets two lines before an ellipsis, and the plan title
                  // under it gives way first.
                  Text(name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(fontSize: 15.5)),
                  const SizedBox(height: 3),
                  Text(
                    _subtitle(client),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.subtitle.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ScriptText(
                  '${client.sessionsThisWeek}',
                    style: AppTypography.title.copyWith(fontSize: 16, color: AppColors.red)),
                // ScriptText isolates the Arabic run, so a small caption keeps
                // its letters joined and the 3/8 cannot reorder.
                ScriptText(AppLocalizations.of(context).thisWeek,
                    style: AppTypography.caption.copyWith(fontSize: 10)),
                if (client.programWeek != null && client.programWeeks != null) ...[
                  const SizedBox(height: 3),
                  ScriptText(
                      AppLocalizations.of(context)
                          .weekShort(client.programWeek!, client.programWeeks!),
                      style: AppTypography.caption.copyWith(fontSize: 10)),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// What is true about him, and nothing that is not: a client with no program
  /// says so rather than showing an empty week.
  String _subtitle(CoachClient client) =>
      client.hasProgram ? client.programTitle! : 'No program assigned yet';

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: ScriptText(
                  'No clients yet. A client shows up here while his subscription is active, '
        'so this fills in when someone subscribes to you.',
        style: AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5),
      ),
    );
  }
}

/// The list with no backend: two clients in different states, one with a
/// program and one without.
final List<CoachClient> _demoClients = [
  CoachClient(
    id: 'demo-client-1',
    fullName: 'Mahmoud Mohamed',
    goal: 'build_muscle',
    programTitle: 'Hypertrophy block A',
    programWeek: 2,
    programWeeks: 4,
    sessionsThisWeek: 3,
    lastTrainedOn: DateTime(2026, 12, 13),
  ),
  const CoachClient(id: 'demo-client-2', fullName: 'Omar Hassan', sessionsThisWeek: 1),
];
