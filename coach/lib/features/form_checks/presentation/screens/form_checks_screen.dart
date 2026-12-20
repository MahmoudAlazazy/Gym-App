import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_header.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/row_chevron.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/form_check.dart';
import '../form_checks_cubit.dart';
import 'form_check_screen.dart';

/// The clips his clients sent him to look at.
///
/// The client app tells the client his coach checks the form and answers, so
/// this is the coach's side of that sentence: the same rows, the same order of
/// business - what still needs an answer first.
class FormChecksScreen extends StatefulWidget {
  const FormChecksScreen({super.key, this.controller});

  final FormChecksCubit? controller;

  @override
  State<FormChecksScreen> createState() => _FormChecksScreenState();
}

class _FormChecksScreenState extends State<FormChecksScreen> {
  FormChecksCubit? _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller;
  }

  /// The screen's own repository comes from the scope, and the scope may only be
  /// read once the widget is mounted: reading it in initState is the assertion
  /// Flutter raises for a dependency taken too early. The guard keeps the second
  /// and later calls from building a second controller.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final repo = AppScope.of(context).formChecks;
    if (repo == null) return;
    _controller = FormChecksCubit(repo);
    _controller!.load();
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return _body(context, null);
    return BlocBuilder<FormChecksCubit, FormChecksState>(
      bloc: controller,
      builder: (_, __) => _body(context, controller),
    );
  }

  Widget _body(BuildContext context, FormChecksCubit? controller) {
    final l = AppLocalizations.of(context);
    final checks = controller?.state.checks ?? const <FormCheck>[];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: CoachHeader(
                eyebrow: l.formChecksEyebrow,
                title: l.formChecksTitle,
                trailing: controller == null
                    ? null
                    : Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.hairline),
                        ),
                        child: ScriptText('${controller.state.waiting.length}',
                            style: AppTypography.title
                                .copyWith(fontSize: 15, color: AppColors.textSecondary)),
                      ),
              ),
            ),
            Expanded(child: _content(context, l, controller, checks)),
          ],
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    AppLocalizations l,
    FormChecksCubit? controller,
    List<FormCheck> checks,
  ) {
    if (controller == null) {
      return Center(
        child: EmptyState(
          icon: Icons.videocam_off_outlined,
          title: l.formChecksTitle,
          body: l.formChecksNotConnected,
        ),
      );
    }
    if (controller.state.failed && checks.isEmpty) {
      return Center(
        child: LoadErrorState(
          title: l.loadErrorTitle,
          message: l.loadErrorBody,
          retryLabel: l.retry,
          onRetry: controller.state.busy ? null : () => controller.load(),
        ),
      );
    }
    if (checks.isEmpty) {
      return Center(
        child: EmptyState(
          icon: Icons.videocam_outlined,
          title: l.formChecksTitle,
          body: l.formChecksEmpty,
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      itemCount: checks.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) => _card(context, l, controller, checks[index]),
    );
  }

  Widget _card(
    BuildContext context,
    AppLocalizations l,
    FormChecksCubit controller,
    FormCheck check,
  ) {
    final answered = check.isAnswered;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => FormCheckScreen(formCheck: check, controller: controller),
        ));
        await controller.load();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: answered ? AppColors.hairline : AppColors.redDeep),
        ),
        child: Row(
          children: [
            UserAvatar(name: check.clientName, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(
                    check.clientName.isEmpty ? l.clientNoName : check.clientName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (check.exercise != null && check.exercise!.isNotEmpty)
                        Flexible(
                          child: ScriptText(check.exercise!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.subtitle.copyWith(fontSize: 12)),
                        ),
                      if (check.durationLabel != null) ...[
                        const SizedBox(width: 8),
                        ScriptText(check.durationLabel!,
                            style: AppTypography.caption
                                .copyWith(fontSize: 11, color: AppColors.textDim)),
                      ],
                    ],
                  ),
                  if (check.createdAt != null) ...[
                    const SizedBox(height: 3),
                    ScriptText(DateLabels.short(l, check.createdAt!),
                        style: AppTypography.caption
                            .copyWith(fontSize: 10.5, color: AppColors.textDim)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: answered ? AppColors.surfaceRaised : AppColors.redGlow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: ScriptText(
                answered ? l.formCheckAnswered : l.formCheckWaiting,
                style: AppTypography.caption.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: answered ? AppColors.textSecondary : AppColors.red,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const RowChevron(),
          ],
        ),
      ),
    );
  }
}
