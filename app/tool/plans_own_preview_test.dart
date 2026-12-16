// PREVIEW ONLY - nothing in lib/ is changed by this file.
//
// The Plans screen with his own workouts on it, and with nothing at all on it.
// State A: the coach's week as it is today, plus the workout he built himself as
// one more session. State B: no coach plan and nothing of his own, where the
// build-your-own offer appears.
//
//   cd backend && node dist/index.js &
//   flutter test --no-pub tool/plans_own_preview_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/ui/theme/app_typography.dart';
import 'package:gym_app/core/ui/widgets/script_text.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }

  await load('Inter', [
    'assets/fonts/Inter-400.ttf',
    'assets/fonts/Inter-500.ttf',
    'assets/fonts/Inter-600.ttf',
    'assets/fonts/Inter-700.ttf',
  ]);
  await load('Cairo', [
    'assets/fonts/Cairo-400.ttf',
    'assets/fonts/Cairo-600.ttf',
    'assets/fonts/Cairo-700.ttf',
  ]);
  await load('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-700.ttf',
    'assets/fonts/BarlowCondensed-800.ttf',
  ]);
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

class _Session {
  const _Session(this.title, this.meta,
      {this.done = false, this.next = false, this.mine = false});
  final String title;
  final String meta;
  final bool done;
  final bool next;
  final bool mine;
}

/// The Plans screen as I would build it with his own workouts on it.
class PlansOwnPreview extends StatelessWidget {
  const PlansOwnPreview(
      {super.key, required this.coachName, required this.sessions});

  final String? coachName;
  final List<_Session> sessions;

  static const _days = ['حد', 'اتنين', 'تلات', 'أربع', 'خميس', 'جمعة', 'سبت'];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  const Icon(Icons.calendar_month_outlined,
                      size: 22, color: Colors.white),
                  const Spacer(),
                  Column(
                    children: [
                      Row(
                        children: [
                          Text(l.yourPlanTitle,
                              style: AppTypography.screenTitle
                                  .copyWith(fontSize: 26, height: 0.95)),
                          const SizedBox(width: 4),
                          const Icon(Icons.keyboard_arrow_down_rounded,
                              size: 22, color: Colors.white),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (coachName != null)
                        Text(l.coachLine(coachName!),
                            style:
                                AppTypography.subtitle.copyWith(fontSize: 12)),
                    ],
                  ),
                  const Spacer(),
                  const SizedBox(width: 22),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 7; i++)
                    Column(
                      children: [
                        Text(_days[i],
                            style: AppTypography.caption.copyWith(
                                fontSize: 10.5, color: AppColors.textDim)),
                        const SizedBox(height: 5),
                        Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: i == 1 ? AppColors.red : AppColors.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.hairline),
                          ),
                          child: Text('${13 + i}',
                              style: AppTypography.title.copyWith(
                                  fontSize: 14,
                                  color: i == 1
                                      ? Colors.white
                                      : AppColors.textSecondary)),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: sessions.isEmpty
                  ? _offer(context)
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: sessions.length + 1,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        if (i == sessions.length) return _makeYourOwn();
                        return _card(sessions[i]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// The offer, when there is nothing at all: no coach plan, nothing of his own.
  Widget _offer(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.hairline),
              ),
              child: const Icon(Icons.fitness_center_rounded,
                  size: 28, color: AppColors.red),
            ),
            const SizedBox(height: 16),
            Text('معندكش خطة من المدرب',
                textAlign: TextAlign.center,
                style: AppTypography.title.copyWith(fontSize: 18)),
            const SizedBox(height: 8),
            Text(
                'اعمل خطتك بنفسك: اختار التمارين، حدد المجموعات والتكرارات والوزن، واحفظها وابدأ التمرين.',
                textAlign: TextAlign.center,
                style: AppTypography.subtitle.copyWith(
                    fontSize: 13, height: 1.6, color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.red,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {},
                icon: const Icon(Icons.add_rounded,
                    size: 20, color: Colors.white),
                label: Text('اعمل خطة بنفسك',
                    style: AppTypography.title
                        .copyWith(fontSize: 16, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The same offer as one more row at the bottom of a week that has sessions.
  Widget _makeYourOwn() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.red, width: 1.3),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.add_rounded, size: 19, color: AppColors.red),
          const SizedBox(width: 8),
          Text('اعمل خطة بنفسك',
              style: AppTypography.label
                  .copyWith(fontSize: 13.5, color: AppColors.red)),
        ],
      ),
    );
  }

  Widget _card(_Session session) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: session.next ? const Color(0xFF3A1414) : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: session.next ? AppColors.red : AppColors.hairline),
      ),
      child: Row(
        children: [
          if (session.done)
            const Icon(Icons.check_circle_rounded,
                size: 26, color: AppColors.greenBright)
          else if (session.mine)
            const Icon(Icons.person_rounded, size: 24, color: AppColors.red)
          else
            const SizedBox(width: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(session.title,
                    softWrap: true,
                    style: AppTypography.title
                        .copyWith(fontSize: 17, height: 1.2)),
                const SizedBox(height: 5),
                Text(session.meta,
                    style: AppTypography.caption.copyWith(
                        fontSize: 11.5, color: AppColors.textSecondary)),
              ],
            ),
          ),
          if (session.mine)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.red),
              ),
              child: Text('تمرينتي',
                  style: AppTypography.caption
                      .copyWith(fontSize: 10, color: AppColors.red)),
            ),
        ],
      ),
    );
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the plans screen with his own workout, and with nothing',
      (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'http://localhost:8099');
    late List<_Session> sessions;
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/demo_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      final data = await api.get('/api/v1/client/program');
      final map = (data as Map).map((k, v) => MapEntry('$k', v));
      sessions = [];
      final days = (map['days'] as List?) ?? const [];
      for (final day in days) {
        if (day is! Map) continue;
        final status = day['assignment_status'];
        sessions.add(_Session(
          '${day['workout_title'] ?? ''}',
          '${day['duration_minutes'] ?? 0} دقيقة · ${day['exercise_count'] ?? 0} تمارين',
          done: status == 'done',
          next: status != 'done' && sessions.every((s) => s.done),
        ));
      }
      // His own, from the same answer.
      for (final day in (map['own_days'] as List?) ?? const []) {
        if (day is! Map) continue;
        sessions.add(_Session(
          '${day['workout_title'] ?? ''}',
          '${day['exercise_count'] ?? 0} تمارين · من صنعك',
          mine: true,
        ));
      }
    });

    tester.view.physicalSize = const Size(672, 1900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    Future<void> shoot(String name, List<_Session> list, String? coach) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: PlansOwnPreview(coachName: coach, sessions: list),
        ));
        await tester.pumpAndSettle();
      });
      await expectLater(
          find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
    }

    await shoot('pv-plans-own', sessions, 'Ahmed Shawky');
    await shoot('pv-plans-empty', const [], null);
  });
}
