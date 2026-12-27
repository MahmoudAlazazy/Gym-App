// One entry the host adds around a screen it may not edit.

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';

class NavEntry {
  const NavEntry(this.label, this.onTap, {this.icon});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
}

/// A screen plus the entries the flow needs from it.
///
/// The brief for the navigation work forbids editing any file under
/// `presentation/screens/`, and several screens expose no callback for the next
/// step in the graph (Home has no page above it any more, Profile has no "credits",
/// Plan has no "client plan"). This host wraps such a screen and puts the entry
/// in a slim bar above it, so the edge exists in the running app without the
/// screen file changing by a byte.
///
/// The bar is deliberately quiet: one line, small labels, the same surface and
/// hairline the rest of the app uses, so it reads as part of the chrome rather
/// than a new section of the screen.
class EntryBarHost extends StatelessWidget {
  const EntryBarHost({
    super.key,
    required this.child,
    this.entries = const [],
    this.showWhenEmpty = false,
  });

  final Widget child;
  final List<NavEntry> entries;

  /// When every entry is empty the bar disappears; this forces it to stay,
  /// which only the index uses.
  final bool showWhenEmpty;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty && !showWhenEmpty) return child;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SafeArea(
          bottom: false,
          child: SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: entries.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final entry = entries[i];
                return Center(
                  child: GestureDetector(
                    onTap: entry.onTap,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (entry.icon != null) ...[
                            Icon(entry.icon,
                                size: 12, color: AppColors.textDim),
                            const SizedBox(width: 5),
                          ],
                          Text(entry.label,
                              style: AppTypography.label.copyWith(
                                  fontSize: 10.5,
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}
