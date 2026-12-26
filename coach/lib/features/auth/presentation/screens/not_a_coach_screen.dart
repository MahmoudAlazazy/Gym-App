import 'package:flutter/material.dart';

import '../../../coach_onboarding/data/coach_application_repository.dart';
import '../../di/auth_module.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/auth_surface.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../coach_onboarding/presentation/coach_application_flow.dart';
import '../session_cubit.dart';

/// Shown when the account signed in fine but is not a coach account. The app
/// says so and offers the way back; it never opens a coach's screens for him.
class NotACoachScreen extends StatelessWidget {
  const NotACoachScreen({super.key, required this.session});

  final SessionCubit session;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full bleed, held to the right of the frame so the rack and the red
          // light stay in shot at any screen height.
          Image.asset('assets/images/auth_bg.jpg',
              fit: BoxFit.cover, alignment: Alignment.centerRight),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xB3050505), Color(0xCC050505), Color(0xE6050505)],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),
          AuthSafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: const BoxDecoration(
                      color: Color(0xFF170A0B),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.badge_outlined, size: 32, color: AppColors.red),
                  ),
                  const SizedBox(height: 22),
                  ScriptText(l.notCoachTitle,
                      textAlign: TextAlign.center,
                      style: AppTypography.title.copyWith(fontSize: 19)),
                  const SizedBox(height: 10),
                  ScriptText(l.notCoachBody,
                      textAlign: TextAlign.center,
                      style: AppTypography.subtitle
                          .copyWith(fontSize: 13, height: 1.55, color: AppColors.textDim)),
                  const SizedBox(height: 26),
                  PrimaryButton(
                    label: l.registerAsCoach,
                    expanded: false,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CoachApplicationFlow(
                          repository: authContainer<CoachApplicationRepository>(),
                          // A submitted application ends at sign-in: there is
                          // nothing to open until the admin approves it.
                          onDone: () => session.signOut(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => session.signOut(),
                    child: ScriptText(l.backToSignIn,
                        style: AppTypography.caption.copyWith(
                            fontSize: 12.5, color: AppColors.textSecondary)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
