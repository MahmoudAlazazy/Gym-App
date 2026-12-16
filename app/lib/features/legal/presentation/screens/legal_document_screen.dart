import 'package:flutter/material.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_typography.dart';
import 'package:gym_app/core/ui/widgets/screen_header.dart';
import 'package:gym_app/core/ui/widgets/script_text.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// A short document, honestly labelled: it is a draft, and it says so above the
/// text rather than in a footnote. One paragraph per line, so a long line never
/// turns into a wall.
class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen(
      {super.key, required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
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
                    child: ScriptText(title,
                        style: AppTypography.screenTitle
                            .copyWith(fontSize: 24, height: 1)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: const Color(0x1AF5C542),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x66F5C542)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 18, color: Color(0xFFF5C542)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(t.legalDraftBanner,
                          style: AppTypography.label.copyWith(
                              fontSize: 12, color: const Color(0xFFF5C542))),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  for (final paragraph in body.split('\n'))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(paragraph,
                          style: AppTypography.subtitle
                              .copyWith(fontSize: 13.5, height: 1.6)),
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
