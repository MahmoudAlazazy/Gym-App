import 'package:flutter/material.dart';

import '../../core/ui/theme/app_colors.dart';

/// Shown instead of the app when the environment is half filled: a URL without
/// a key, a key without a URL, or a URL that is not one. Starting in demo mode
/// here would be a lie, because the person who set one of the two values
/// expects the real project.
class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: AppColors.field,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.report_gmailerrorred, color: Color(0xFFFF5A5A)),
                    SizedBox(width: 10),
                    Text(
                      'Supabase is half configured',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  style: const TextStyle(
                    color: Color(0xFFE6E6E6),
                    fontSize: 15,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Fix it in one of two ways:',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                const SelectableText(
                  'flutter run --dart-define-from-file=env.json\n'
                  'flutter run --dart-define=SUPABASE_URL=https://<ref>.supabase.co '
                  '--dart-define=SUPABASE_ANON_KEY=<anon key>',
                  style: TextStyle(
                    color: Color(0xFFB8B8B8),
                    fontSize: 13,
                    height: 1.5,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'env.example.json is the committed template: copy it to env.json '
                  'and fill the two values in.',
                  style: TextStyle(color: Color(0xFF8C8C8C), fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
