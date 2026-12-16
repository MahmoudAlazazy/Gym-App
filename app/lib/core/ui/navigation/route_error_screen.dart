// Shown when a route is opened without the argument it needs, or with one of
// the wrong type.
//
// It exists so a bad deep link or a stale bookmark lands on a screen that says
// what happened and offers a way back, instead of throwing inside a widget's
// build and taking the whole app down.

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class RouteErrorScreen extends StatelessWidget {
  const RouteErrorScreen({super.key, required this.route, this.detail});

  final String route;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.alt_route_rounded,
                  size: 34, color: AppColors.red),
              const SizedBox(height: 12),
              Text('This screen could not open',
                  textAlign: TextAlign.center,
                  style: AppTypography.title.copyWith(fontSize: 17)),
              const SizedBox(height: 8),
              Text(
                detail ??
                    'The route $route was opened without the data it needs.',
                textAlign: TextAlign.center,
                style: AppTypography.subtitle.copyWith(
                    fontSize: 13, height: 1.5, color: AppColors.textDim),
              ),
              const SizedBox(height: 18),
              OutlinedButton(
                onPressed: () => Navigator.of(context).maybePop(),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.red),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text('Go back',
                    style: AppTypography.label.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.red)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
