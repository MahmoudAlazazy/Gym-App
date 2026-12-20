import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:gym_app/core/ui/widgets/forward_arrow.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/auth_backdrop.dart';

/// The client's own registration and questionnaire set (references sent
/// 23:30): a five step dot-progress sequence, his copy and his tile counts.
class QuestionnaireScaffold extends StatelessWidget {
  const QuestionnaireScaffold({
    super.key,
    required this.step,
    required this.title,
    this.subtitle,
    required this.child,
    required this.actionLabel,
    this.onAction,
    this.showBack = true,
    this.showArrow = true,
    this.showSteps = true,
    this.footer,
    this.backdrop,
    this.subtitleWidget,
    this.showAction = true,
  });

  /// 1-based step number, out of five.
  final int step;
  final String title;
  final String? subtitle;

  /// A subtitle that is not plain grey text, such as the confirmation line,
  /// which keeps the subtitle's place under the title.
  final Widget? subtitleWidget;
  final Widget child;
  final String actionLabel;
  final VoidCallback? onAction;

  /// False on a screen that has nothing left to submit.
  final bool showAction;
  final bool showBack;
  final bool showArrow;

  /// The five-step indicator belongs to the questionnaire. The auth screens use
  /// this shell for its layout but are not steps in it, so they turn it off.
  final bool showSteps;
  final Widget? footer;

  /// His artwork behind the whole screen. The questionnaire leaves it null and
  /// stays on the flat surface; the two auth screens pass their photograph.
  final String? backdrop;

  @override
  Widget build(BuildContext context) {
    final surface = SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 34,
                  child: showBack
                      ? GestureDetector(
                          onTap: () => Navigator.of(context).maybePop(),
                          child: const Icon(Icons.arrow_back,
                              size: 22, color: Colors.white),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                    child: showSteps
                        ? SegmentedProgress(step: step)
                        : const SizedBox.shrink()),
              ],
            ),
            const SizedBox(height: 22),
            Text(title,
                style: AppTypography.title
                    .copyWith(fontSize: 26, letterSpacing: -0.5, height: 1.15)),
            if (subtitleWidget != null) ...[
              const SizedBox(height: 6),
              subtitleWidget!,
            ] else if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!,
                  style: AppTypography.subtitle.copyWith(fontSize: 13)),
            ],
            const SizedBox(height: 20),
            // The content block and the button travel together, centred in
            // the space under the title. Pinning the button to the bottom
            // edge left a void between a short form and its own submit, which
            // read as an unfinished screen.
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        child,
                        const SizedBox(height: 20),
                        if (showAction) _action(context),
                        if (footer != null) ...[
                          const SizedBox(height: 12),
                          footer!
                        ],
                        if (showSteps) ...[
                          const SizedBox(height: 10),
                          Center(child: DotsProgress(step: step)),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: backdrop == null
          ? surface
          : Stack(
              fit: StackFit.expand,
              children: [AuthBackdrop(asset: backdrop!), surface]),
    );
  }

  Widget _action(BuildContext context) {
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onAction ?? () {},
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.red,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(actionLabel,
                style: AppTypography.label
                    .copyWith(fontSize: 15.5, fontWeight: FontWeight.w700)),
            if (showArrow) ...[
              const SizedBox(width: 8),
              const ForwardArrow(size: 18, color: Colors.white),
            ],
          ],
        ),
      ),
    );
  }
}

/// Five red segments across the top of every questionnaire screen.
class SegmentedProgress extends StatelessWidget {
  const SegmentedProgress({super.key, required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 1; i <= 5; i++) ...[
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i <= step ? AppColors.red : const Color(0xFF262626),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          if (i != 5) const SizedBox(width: 5),
        ],
      ],
    );
  }
}

/// Five dots at the bottom, the active one stretched into a pill.
class DotsProgress extends StatelessWidget {
  const DotsProgress({super.key, required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 1; i <= 5; i++) ...[
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: i == step ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == step ? AppColors.red : AppColors.lineSoft,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          if (i != 5) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

/// Field with a leading icon, as in his register and goal screens.
class QField extends StatelessWidget {
  const QField({
    super.key,
    required this.icon,
    required this.hint,
    this.obscure = false,
    this.trailing,
    this.keyboard,
    this.controller,
    this.autofillHints,
    this.inputFormatters,
  });

  final IconData icon;
  final String hint;
  final bool obscure;
  final Widget? trailing;
  final TextInputType? keyboard;
  final TextEditingController? controller;

  /// What the platform may fill in for this field, such as a one-time code the
  /// system has seen in a message or a mail.
  final Iterable<String>? autofillHints;

  /// Applied on a paste as well as on a keystroke, so pasted text is cleaned
  /// before it reaches the controller.
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceDeep,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          Icon(icon, size: 19, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: obscure,
              keyboardType: keyboard,
              autofillHints: autofillHints,
              inputFormatters: inputFormatters,
              style: AppTypography.label.copyWith(fontSize: 14),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: AppTypography.subtitle
                    .copyWith(fontSize: 13.5, color: const Color(0xFF6E6E6E)),
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Selectable tile used by the goal, days and place steps.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.label,
    this.subLabel,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.height = 86,
    this.large = false,
  });

  final String label;
  final String? subLabel;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final double height;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: selected ? AppColors.wine : AppColors.surfaceDeep,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.red : AppColors.hairline,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: large
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon,
                            size: 28,
                            color: selected ? AppColors.red : Colors.white),
                        const SizedBox(height: 10),
                        Text(label,
                            textAlign: TextAlign.center,
                            style: AppTypography.title.copyWith(fontSize: 16)),
                        if (subLabel != null) ...[
                          const SizedBox(height: 3),
                          Text(subLabel!,
                              textAlign: TextAlign.center,
                              style: AppTypography.subtitle
                                  .copyWith(fontSize: 11.5)),
                        ],
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon,
                            size: 24,
                            color: selected ? AppColors.red : Colors.white),
                        const SizedBox(height: 8),
                        Text(label,
                            textAlign: TextAlign.center,
                            style: AppTypography.title
                                .copyWith(fontSize: 15, height: 1.2)),
                        if (subLabel != null) ...[
                          const SizedBox(height: 2),
                          Text(subLabel!,
                              style: AppTypography.subtitle
                                  .copyWith(fontSize: 11.5)),
                        ],
                      ],
                    ),
            ),
            if (selected)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                      color: AppColors.red, shape: BoxShape.circle),
                  child: const Icon(Icons.check, size: 12, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
