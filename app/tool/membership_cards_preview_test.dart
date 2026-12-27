// Preview of the memberships the admin described, drawn to compare against his
// reference. Not the app's screens: throwaway widget trees on the app's own
// theme, colours and type. Real tier data for the demo coach.
//
//   flutter test tool/membership_cards_preview_test.dart --update-goldens
//
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/ui/theme/app_typography.dart';
import 'package:gym_app/core/utils/formatters.dart';

const _name = 'Ahmed Shawky';
const _headline = 'Strength & Muscle';
const _reviews = 17;
const _years = 8;
const _clients = 2;
const _sessionsPerWeek = 4;
const _bio =
    'Strength and muscle building. A demo account for showing the app.';

/// The coach's three real tiers from /client/coaches/<id>/plans: name, price in
/// minor units, interval in months, and the features the API returns.
const _tiers = <(String, int, int, List<String>)>[
  ('Monthly', 45000, 1, ['4 sessions', 'Weekly follow-up', 'Nutrition plan']),
  (
    '3 Months',
    120000,
    3,
    ['12 sessions', 'Weekly follow-up', 'Nutrition plan']
  ),
  ('Premium', 200000, 6, ['30 sessions', 'Weekly follow-up', 'Nutrition plan']),
];

const _selected = 1;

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

Future<void> _shoot(
    WidgetTester tester, String name, Widget screen, Size size) async {
  tester.view.physicalSize = size;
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

  testWidgets('preview: coach profile, membership cards', (tester) async {
    await _shoot(
        tester, 'pv-cards-profile', const _Profile(), const Size(824, 2380));
  });

  testWidgets('preview: receipt step', (tester) async {
    await _shoot(
        tester, 'pv-cards-receipt', const _Receipt(), const Size(824, 1500));
  });

  testWidgets('preview: receipt step, changing the tier', (tester) async {
    await _shoot(tester, 'pv-cards-switching', const _Receipt(switching: true),
        const Size(824, 2100));
  });

  testWidgets('preview: receipt step, sent', (tester) async {
    await _shoot(tester, 'pv-cards-sent', const _Receipt(sent: true),
        const Size(824, 1500));
  });
}

String _price(int minor) => Formatters.egp(minor);

String _suffix(int months) => months == 1 ? '/ month' : '/ $months months';

IconData _iconFor(String feature) {
  final f = feature.toLowerCase();
  if (f.contains('session')) return Icons.fitness_center_rounded;
  if (f.contains('follow')) return Icons.event_repeat_rounded;
  if (f.contains('nutrition') || f.contains('meal'))
    return Icons.restaurant_rounded;
  return Icons.check_circle_outline_rounded;
}

// ------------------------------------------------------------------ the page
class _Profile extends StatelessWidget {
  const _Profile();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 260,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset('assets/images/coach1.jpg',
                            fit: BoxFit.cover),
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
                          bottom: 16,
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
                                const Text('4.6',
                                    style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white)),
                                const SizedBox(width: 6),
                                Text('($_reviews reviews)',
                                    style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textDim)),
                              ]),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Row(children: [
                      Expanded(
                          child: _StatTile(
                              icon: Icons.calendar_today_outlined,
                              value: '$_years',
                              unit: '')),
                      SizedBox(width: 10),
                      Expanded(
                          child: _StatTile(
                              icon: Icons.people_alt_outlined,
                              value: '$_clients',
                              unit: '')),
                      SizedBox(width: 10),
                      Expanded(
                          child: _StatTile(
                              icon: Icons.fitness_center_rounded,
                              value: '$_sessionsPerWeek',
                              unit: ' / Week')),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('About',
                            style: AppTypography.sectionTitle
                                .copyWith(fontSize: 20)),
                        const SizedBox(height: 6),
                        Text(_bio,
                            style: AppTypography.bodyText.copyWith(
                                fontSize: 13,
                                height: 1.4,
                                color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text('Memberships',
                        style:
                            AppTypography.sectionTitle.copyWith(fontSize: 20)),
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < _tiers.length; i++)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: _MembershipCard(
                        name: _tiers[i].$1,
                        price: _price(_tiers[i].$2),
                        suffix: _suffix(_tiers[i].$3),
                        features: _tiers[i].$4,
                        selected: i == _selected,
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
            child: SizedBox(
              height: 52,
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.redDeep,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Continue with membership',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ],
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
      {required this.icon, required this.value, required this.unit});
  final IconData icon;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 81,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: Colors.white),
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: AppTypography.stat),
              if (unit.isNotEmpty)
                Text(unit,
                    style: AppTypography.subtitle.copyWith(fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}

/// One membership: the tier and its price on the left, its own features on the
/// right, and a badge on the card he is on.
class _MembershipCard extends StatelessWidget {
  const _MembershipCard({
    required this.name,
    required this.price,
    required this.suffix,
    required this.features,
    required this.selected,
    this.actionLabel = 'View details',
  });

  final String name;
  final String price;
  final String suffix;
  final List<String> features;
  final bool selected;

  /// What the link on an unselected card says. On the profile it opens the
  /// tier's details; on the receipt step a tap picks that tier instead.
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF150E0F) : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: selected ? AppColors.red : AppColors.hairlineStrong,
                width: selected ? 1.5 : 1),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.calendar_month_rounded,
                  size: 18,
                  color: selected ? AppColors.red : AppColors.textSecondary),
              const SizedBox(width: 10),
              SizedBox(
                width: 134,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: AppTypography.title.copyWith(
                            fontSize: 14.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(price,
                              style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? AppColors.red
                                      : AppColors.textPrimary)),
                          const SizedBox(width: 4),
                          Text(suffix,
                              style: AppTypography.subtitle.copyWith(
                                  fontSize: 10.5, color: AppColors.textDim)),
                        ],
                      ),
                    ),
                    if (!selected) ...[
                      const SizedBox(height: 8),
                      Row(children: [
                        Text(actionLabel,
                            style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.red)),
                        Icon(Icons.arrow_forward_rounded,
                            size: 12, color: AppColors.red),
                      ]),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(width: 1, height: 62, color: AppColors.hairline),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final feature in features)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(_iconFor(feature),
                                size: 12, color: AppColors.textDim),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(feature,
                                  style: AppTypography.subtitle.copyWith(
                                      fontSize: 11,
                                      height: 1.25,
                                      color: AppColors.textSecondary)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (selected)
          Positioned(
            top: -9,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                  color: AppColors.red,
                  borderRadius: BorderRadius.circular(20)),
              child: const Text('Selected',
                  style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
            ),
          ),
      ],
    );
  }
}

// ------------------------------------------------------- the receipt step
class _Receipt extends StatelessWidget {
  const _Receipt({this.sent = false, this.switching = false});
  final bool sent;

  /// The tier list is open on this step: the client tapped the card to change
  /// the tier he is buying.
  final bool switching;

  @override
  Widget build(BuildContext context) {
    final tier = _tiers[_selected];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // The header sits below the status bar with room above it, and the
          // page starts under a hairline instead of under the title.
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
                  child: Text('Membership',
                      textAlign: TextAlign.center,
                      style: AppTypography.title.copyWith(fontSize: 17)),
                ),
                const SizedBox(width: 44),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Text('With $_name',
                    style: AppTypography.subtitle
                        .copyWith(fontSize: 12.5, color: AppColors.textDim)),
                const SizedBox(height: 14),
                if (sent) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.gold),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.hourglass_top_rounded,
                            size: 20, color: AppColors.gold),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Request sent. The club checks the transfer and starts the plan.',
                            style: AppTypography.subtitle.copyWith(
                                fontSize: 12.5,
                                height: 1.45,
                                color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                // What he chose, as the same card the coach profile shows: the
                // step he is on is the tier he picked, not a summary of it. A tap
                // on it opens the other two, and picking one changes what this
                // step is buying.
                if (switching)
                  for (var i = 0; i < _tiers.length; i++)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(0, 8, 0, 12),
                      child: _MembershipCard(
                        name: _tiers[i].$1,
                        price: _price(_tiers[i].$2),
                        suffix: _suffix(_tiers[i].$3),
                        features: _tiers[i].$4,
                        selected: i == _selected,
                        actionLabel: 'Select',
                      ),
                    )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _MembershipCard(
                      name: tier.$1,
                      price: _price(tier.$2),
                      suffix: _suffix(tier.$3),
                      features: tier.$4,
                      selected: true,
                    ),
                  ),
                const SizedBox(height: 18),
                Text('Transfer receipt',
                    style: AppTypography.title.copyWith(fontSize: 15)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(14),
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
                                  ? 'instapay-receipt.jpg'
                                  : 'Upload the receipt picture',
                              style:
                                  AppTypography.title.copyWith(fontSize: 13.5)),
                          const SizedBox(height: 2),
                          Text(
                              sent
                                  ? 'Uploaded'
                                  : 'A photo or a PDF of the transfer',
                              style: AppTypography.caption.copyWith(
                                  fontSize: 11.5,
                                  color: sent
                                      ? AppColors.green
                                      : AppColors.textDim)),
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
                      disabledBackgroundColor: AppColors.surfaceInset,
                      disabledForegroundColor: AppColors.textDim,
                      elevation: 0,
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
