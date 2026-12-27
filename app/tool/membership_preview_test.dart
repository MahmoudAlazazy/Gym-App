// Previews for the memberships redesign, drawn to compare against the admin's
// instructions. Not the app's screens and not wired to anything: throwaway
// widget trees that use the app's own theme, colours and type so the comparison
// is fair. Run with:
//
//   flutter test tool/membership_preview_test.dart --update-goldens
//
// and the PNGs land in tool/goldens/.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/ui/theme/app_typography.dart';
import 'package:gym_app/core/utils/formatters.dart';

// Real values for the demo coach, from GET /api/v1/client/coaches.
const _name = 'Ahmed Shawky';
const _headline = 'Strength & Muscle';
const _rating = '4.6';
const _reviews = 17;
const _years = 8;
const _clients = 2;
const _sessionsPerWeek = 4;
const _bio =
    'Strength and muscle building. A demo account for showing the app.';

// The coach's three real tiers, from /client/coaches/<id>/plans: name, price in
// minor units, interval, and the features the API returns for each.
const _tiers = <(String, int, String, List<String>)>[
  (
    'Monthly',
    45000,
    '1 month',
    ['4 sessions', 'Weekly follow-up', 'Nutrition plan']
  ),
  (
    '3 Months',
    120000,
    '3 months',
    ['12 sessions', 'Weekly follow-up', 'Nutrition plan']
  ),
  (
    'Premium',
    200000,
    '6 months',
    ['30 sessions', 'Weekly follow-up', 'Nutrition plan']
  ),
];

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
  await load('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-700.ttf',
    'assets/fonts/BarlowCondensed-800.ttf',
  ]);
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
  }
}

Future<void> _shoot(WidgetTester tester, String name, Widget screen) async {
  tester.view.physicalSize = const Size(824, 1784);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    home: screen,
  ));
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final widget = element.widget as Image;
      await precacheImage(widget.image, element)
          .timeout(const Duration(seconds: 10), onTimeout: () {})
          .catchError((Object _) {});
    }
  });
  await tester.pump(const Duration(milliseconds: 300));
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('preview: coach profile with memberships', (tester) async {
    await _shoot(
        tester, 'pv-coach-profile-memberships', const _CoachProfilePreview());
  });

  testWidgets('preview: membership detail, choosing', (tester) async {
    await _shoot(
        tester, 'pv-membership-detail', const _MembershipDetailPreview());
  });

  testWidgets('preview: membership detail, sent', (tester) async {
    await _shoot(tester, 'pv-membership-detail-sent',
        const _MembershipDetailPreview(sent: true));
  });
}

// ---------------------------------------------------------------- coach page
class _CoachProfilePreview extends StatelessWidget {
  const _CoachProfilePreview();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 320,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset('assets/images/coach1.jpg', fit: BoxFit.cover),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x66050505),
                          Color(0x22050505),
                          Color(0xF2050505)
                        ],
                        stops: [0, 0.45, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        _RoundIcon(icon: Icons.arrow_back_rounded),
                        _RoundIcon(icon: Icons.ios_share_rounded),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 18,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_name,
                            style: AppTypography.heroTitle.copyWith(
                                fontSize: 26,
                                color: Colors.white,
                                height: 1.1)),
                        const SizedBox(height: 6),
                        Text(_headline,
                            style: AppTypography.subtitle.copyWith(
                                fontSize: 13.5,
                                color: AppColors.textSecondary)),
                        const SizedBox(height: 10),
                        Row(children: [
                          const Icon(Icons.star_rounded,
                              size: 17, color: AppColors.gold),
                          const SizedBox(width: 4),
                          Text(_rating,
                              style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                          const SizedBox(width: 6),
                          Text('($_reviews reviews)',
                              style: const TextStyle(
                                  fontSize: 12.5, color: AppColors.textDim)),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                Expanded(
                    child: _StatTile(
                        icon: Icons.workspace_premium_rounded,
                        value: '$_years+',
                        label: 'Years')),
                SizedBox(width: 10),
                Expanded(
                    child: _StatTile(
                        icon: Icons.people_alt_rounded,
                        value: '$_clients',
                        label: 'Clients')),
                SizedBox(width: 10),
                Expanded(
                    child: _StatTile(
                        icon: Icons.event_available_rounded,
                        value: '$_sessionsPerWeek /',
                        label: 'Week')),
              ]),
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('About',
                      style: AppTypography.title.copyWith(fontSize: 15)),
                  const SizedBox(height: 6),
                  Text(_bio,
                      style: AppTypography.subtitle.copyWith(
                          fontSize: 12.5,
                          height: 1.5,
                          color: AppColors.textDim)),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text('Memberships',
                  style: AppTypography.title.copyWith(fontSize: 15)),
            ),
            const SizedBox(height: 10),
            // Names only, as he asked: no prices, no counts, no description.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  for (final tier in _tiers)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.hairline),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(tier.$1,
                                  style: AppTypography.title
                                      .copyWith(fontSize: 14.5)),
                            ),
                            const Icon(Icons.chevron_right_rounded,
                                size: 18, color: AppColors.textDim),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration:
          const BoxDecoration(color: Color(0x66000000), shape: BoxShape.circle),
      child: Icon(icon, size: 18, color: Colors.white),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile(
      {required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(children: [
        Icon(icon, size: 18, color: AppColors.red),
        const SizedBox(height: 8),
        Text(value,
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
        const SizedBox(height: 3),
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppColors.textDim)),
      ]),
    );
  }
}

// ------------------------------------------------------------ membership page
class _MembershipDetailPreview extends StatelessWidget {
  const _MembershipDetailPreview({this.sent = false});

  final bool sent;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // The header sits below the status bar with room above it, and the
          // content starts under a hairline instead of under the title.
          Container(
            padding: const EdgeInsets.fromLTRB(8, 34, 8, 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.hairline)),
            ),
            child: Row(
              children: [
                const SizedBox(
                  width: 44,
                  child: Icon(Icons.arrow_back_rounded,
                      size: 22, color: Colors.white),
                ),
                Expanded(
                  child: Text('Memberships',
                      textAlign: TextAlign.center,
                      style: AppTypography.title.copyWith(fontSize: 17)),
                ),
                const SizedBox(width: 44),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              children: [
                Text('With $_name',
                    style: AppTypography.subtitle
                        .copyWith(fontSize: 12.5, color: AppColors.textDim)),
                const SizedBox(height: 16),
                if (sent) ...[
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.gold),
                    ),
                    child: Row(children: [
                      const Icon(Icons.hourglass_top_rounded,
                          size: 20, color: AppColors.gold),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Request sent. Your coach checks the transfer and starts the plan.',
                          style: AppTypography.subtitle.copyWith(
                              fontSize: 12.5,
                              height: 1.45,
                              color: AppColors.textSecondary),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 18),
                ],
                Text('Choose a tier',
                    style: AppTypography.title.copyWith(fontSize: 15)),
                const SizedBox(height: 10),
                for (var i = 0; i < _tiers.length; i++) ...[
                  _TierCard(
                    name: _tiers[i].$1,
                    price: _tiers[i].$2,
                    period: _tiers[i].$3,
                    features: _tiers[i].$4,
                    selected: i == 1,
                    bestValue: i == 1,
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 8),
                Text('Transfer receipt',
                    style: AppTypography.title.copyWith(fontSize: 15)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: sent
                            ? AppColors.hairline
                            : AppColors.hairlineStrong),
                  ),
                  child: Row(children: [
                    Icon(
                        sent
                            ? Icons.check_circle_rounded
                            : Icons.upload_file_rounded,
                        size: 20,
                        color: sent ? AppColors.green : AppColors.red),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              sent
                                  ? 'transfer-receipt.jpg'
                                  : 'Attach the transfer receipt',
                              style:
                                  AppTypography.title.copyWith(fontSize: 13.5)),
                          const SizedBox(height: 2),
                          Text(
                              sent
                                  ? 'Uploaded'
                                  : 'A photo or a PDF of the transfer',
                              style: AppTypography.subtitle.copyWith(
                                  fontSize: 11.5, color: AppColors.textDim)),
                        ],
                      ),
                    ),
                    if (!sent)
                      Text('Choose',
                          style: AppTypography.label
                              .copyWith(fontSize: 12, color: AppColors.red)),
                  ]),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: sent ? null : () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          sent ? AppColors.surfaceInset : AppColors.red,
                      foregroundColor: sent ? AppColors.textDim : Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(sent ? 'Request sent' : 'Send request',
                        style: const TextStyle(
                            fontSize: 14.5, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TierCard extends StatelessWidget {
  const _TierCard({
    required this.name,
    required this.price,
    required this.period,
    required this.features,
    required this.selected,
    this.bestValue = false,
  });

  final String name;
  final int price;
  final String period;
  final List<String> features;
  final bool selected;
  final bool bestValue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: selected ? AppColors.red : AppColors.hairline,
            width: selected ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(name, style: AppTypography.title.copyWith(fontSize: 14.5)),
              const SizedBox(width: 8),
              if (bestValue)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                      color: AppColors.red,
                      borderRadius: BorderRadius.circular(20)),
                  child: const Text('Best Value',
                      style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ),
              const Spacer(),
              Text(Formatters.egp(price),
                  style: AppTypography.title.copyWith(fontSize: 16)),
            ],
          ),
          const SizedBox(height: 2),
          Text(period,
              style: AppTypography.subtitle
                  .copyWith(fontSize: 11.5, color: AppColors.textDim)),
          const SizedBox(height: 10),
          for (final feature in features)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(children: [
                const Icon(Icons.check_rounded,
                    size: 14, color: AppColors.green),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(feature,
                      style: AppTypography.subtitle.copyWith(
                          fontSize: 11.5, color: AppColors.textSecondary)),
                ),
              ]),
            ),
        ],
      ),
    );
  }
}
