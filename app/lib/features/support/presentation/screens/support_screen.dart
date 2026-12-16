import 'package:flutter/material.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_typography.dart';
import 'package:gym_app/core/ui/widgets/forward_arrow.dart';
import 'package:gym_app/core/ui/widgets/screen_header.dart';
import 'package:gym_app/core/ui/widgets/script_text.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// Where he goes when something is unclear: the one channel that really exists,
/// which is his coach, and the questions this app can answer by itself.
class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key, this.onMessageCoach});

  final VoidCallback? onMessageCoach;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final faq = <(String, String)>[
      (t.faqRenewQ, t.faqRenewA),
      (t.faqCreditQ, t.faqCreditA),
      (t.faqLanguageQ, t.faqLanguageA),
      (t.faqLibraryQ, t.faqLibraryA),
    ];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 16, 0),
              child: Row(
                children: [
                  const BackChevron(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ScriptText(t.supportTitle,
                        style: AppTypography.screenTitle
                            .copyWith(fontSize: 24, height: 1)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  if (onMessageCoach != null)
                    GestureDetector(
                      onTap: onMessageCoach,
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
                              child: ScriptText(t.supportCoachRow,
                                  style: AppTypography.label
                                      .copyWith(fontSize: 14)),
                            ),
                            const ForwardArrow(
                                size: 18, color: AppColors.textDim),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  for (final item in faq)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ScriptText(item.$1,
                              style:
                                  AppTypography.label.copyWith(fontSize: 14)),
                          const SizedBox(height: 6),
                          Text(item.$2,
                              style: AppTypography.subtitle
                                  .copyWith(fontSize: 12.5, height: 1.5)),
                        ],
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
}
