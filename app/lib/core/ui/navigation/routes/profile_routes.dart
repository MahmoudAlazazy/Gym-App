// The profile routes.

import '../../../../core/ui/theme/app_colors.dart';

import 'package:go_router/go_router.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/forward_arrow.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../features/form_check/analysis/presentation/form_check_analysis_cubit.dart';
import '../nav_support.dart';
import '../route_paths.dart';

ApiContentSource? _contentSource() {
  final api = ServiceLocator.apiClient;
  return api == null ? null : ApiContentSource(api);
}

Map<String, WidgetBuilder> get profileRoutes => {
      profile: profileMenuScreen,
      profileInfo: profileScreen,
      // The pages are the admin's, read from the server by slug. The support page
      // also carries the one affordance text cannot: the way into the chat.
      support: (context) => ContentPageHost(
            slug: 'support',
            source: _contentSource(),
            header: (context) => GestureDetector(
              onTap: () => context.push(chat),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0x33E6171F)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.chat_bubble_outline_rounded,
                        size: 20, color: AppColors.textSecondary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ScriptText(
                          AppLocalizations.of(context).supportCoachRow,
                          style: AppTypography.label.copyWith(fontSize: 14)),
                    ),
                    const ForwardArrow(size: 18, color: AppColors.textDim),
                  ],
                ),
              ),
            ),
          ),
      terms: (context) =>
          ContentPageHost(slug: 'terms', source: _contentSource()),
      privacy: (context) =>
          ContentPageHost(slug: 'privacy', source: _contentSource()),
      // Flutter's own licences page: it reads the licences of every package the
      // app actually ships, so it is the real list and not a copy of it.
      licenses: (_) => LicensePage(
            applicationName: 'FIT CLUB',
            applicationLegalese: 'FIT CLUB',
          ),
      // The announcer wraps home so the live feed runs while he is anywhere
      // on the main screen: the badge moves and the phone gets a line, not
      // just the badge.
      // One shell, one bar, five siblings: the client's root tabs swap in
      // place and each keeps its own state.
      formCheck: (context) => StableController<FormCheckSendCubit>(
            create: () => FormCheckSendCubit(
              upload: ServiceLocator.uploadFormCheckClip,
              save: ServiceLocator.saveFormCheckClip,
              loadCoach: ServiceLocator.loadCoachPresence,
            ),
            builder: (context, controller) {
              final createAnalysis = ServiceLocator.formCheckAnalysis;
              if (createAnalysis == null) {
                return FormCheckScreen(controller: controller);
              }
              return StableController<FormCheckAnalysisCubit>(
                create: createAnalysis,
                builder: (context, analysis) => FormCheckScreen(
                  controller: controller,
                  analysis: analysis,
                ),
              );
            },
          ),
      // The coaches list is the first screen after signing in, so it lives in
      // the shell with the bar under it like any other first tab.
      credits: (_) => CreditsScreen(load: ServiceLocator.loadAttributions),
      screenIndex: (_) => const ScreenIndexScreen(),
    };
