// A visual pass on the coach app: three directions, three reference screens.
//
//   flutter test --no-pub tool/visual_pass_test.dart --update-goldens
//
// Nothing in lib/ is touched here. Each direction draws the same live rows -
// the client directory, the tiers the coach sells, and one client's detail -
// in its own type, colour and layout, so the owner can pick a direction before
// any of the 26 screens is rebuilt. The data comes from
// https://fitclub-api-9nnt.onrender.com during the run, never from demo rows.
import 'dart:io';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/clients/data/api_clients_repository.dart';
import 'package:fit_club_coach/features/clients/domain/client_detail.dart';
import 'package:fit_club_coach/features/clients/domain/coach_client.dart';
import 'package:fit_club_coach/features/clients/presentation/clients_cubit.dart';
import 'package:fit_club_coach/features/memberships/data/api_memberships_repository.dart';
import 'package:fit_club_coach/features/memberships/domain/coach_plan.dart';
import 'package:fit_club_coach/features/memberships/presentation/memberships_cubit.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/material_icon_font.dart';

const String _base = 'https://fitclub-api-9nnt.onrender.com';

class _Store implements TokenStore {
  _Store(this.token);

  final String token;

  @override
  Future<String?> readAccessToken() async => token;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<void> save({required String accessToken, required String refreshToken}) async {}

  @override
  Future<void> clear() async {}
}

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
    'assets/fonts/BarlowCondensed-700-italic.ttf',
    'assets/fonts/BarlowCondensed-800-italic.ttf',
  ]);
  final iconFile = materialIconFont();
  if (iconFile != null) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

// ---------------------------------------------------------------------------
// Live rows, loaded once for the whole run.
// ---------------------------------------------------------------------------
late String _token;

ApiClient _api() => ApiClient(tokenStore: _Store(_token), baseUrl: _base);

List<CoachClient>? _clients;
List<CoachPlan>? _plans;
ClientDetail? _detail;

Future<List<CoachClient>> liveClients(WidgetTester tester) async {
  if (_clients != null) return _clients!;
  final controller = ClientsCubit(ApiClientsRepository(_api()));
  await tester.runAsync(() => controller.load());
  expect(controller.clients, isNotEmpty, reason: 'live directory came back');
  return _clients = controller.clients;
}

Future<List<CoachPlan>> livePlans(WidgetTester tester) async {
  if (_plans != null) return _plans!;
  final controller = MembershipsCubit(ApiMembershipsRepository(_api()));
  await tester.runAsync(() => controller.loadPlans());
  expect(controller.plans, isNotEmpty, reason: 'live tiers came back');
  return _plans = controller.plans;
}

Future<ClientDetail> liveDetail(WidgetTester tester) async {
  if (_detail != null) return _detail!;
  final clients = await liveClients(tester);
  final repo = ApiClientsRepository(_api());
  final controller = ClientDetailCubit(repo, clients.first.id);
  await tester.runAsync(() => controller.load());
  expect(controller.detail, isNotNull, reason: 'live detail came back');
  return _detail = controller.detail!;
}

// ---------------------------------------------------------------------------
// Shared bits
// ---------------------------------------------------------------------------
const List<String> _weekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

String _day(DateTime d) => _weekdays[d.weekday - 1];

String _clock(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour < 12 ? 'ص' : 'م'}';
}

String _count(int value) => value.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]},',
    );

String _money(int minor) => _count(minor ~/ 100);

String _planName(CoachPlan plan) {
  final ar = plan.nameAr?.trim() ?? '';
  return ar.isEmpty ? plan.name : ar;
}

String _clientName(CoachClient c) =>
    (c.fullName?.trim().isNotEmpty ?? false) ? c.fullName!.trim() : 'بدون اسم';

String _initial(String name) => name.characters.first.toUpperCase();

bool _isLatin(String value) {
  final latin = RegExp(r'[A-Za-z]').hasMatch(value);
  final arabic = RegExp(r'[\u0600-\u06FF]').hasMatch(value);
  return latin && !arabic;
}

String _programTitle(CoachClient c) {
  final title = c.programTitleAr?.trim().isNotEmpty == true
      ? c.programTitleAr!.trim()
      : c.programTitle?.trim();
  return (title == null || title.isEmpty) ? 'لا يوجد برنامج بعد' : title;
}

/// The week gets its own line: joined to the title it broke after the last
/// number and left a "4" alone on the next line.
String? _programWeek(CoachClient c) => c.programWeeks == null
    ? null
    : 'الأسبوع ${c.programWeek ?? 1} من ${c.programWeeks}';

/// The count of sessions in Arabic: "لا جلسات", "جلسة واحدة", "جلستان",
/// "3 جلسات". "3 جلسة" is not Arabic and never goes on screen.
String _members(int n) {
  if (n == 1) return 'عضو واحد';
  if (n == 2) return 'عضوان';
  if (n <= 10) return '$n أعضاء';
  return '$n عضوًا';
}

String _sessions(int n) {
  if (n == 0) return 'لا جلسات';
  if (n == 1) return 'جلسة واحدة';
  if (n == 2) return 'جلستان';
  if (n <= 10) return '$n جلسات';
  return '$n جلسة';
}

/// 1 -> "كل شهر", 2 -> "كل شهرين", 3 -> "كل 3 شهور". "كل 1 شهور" is not Arabic.
String _interval(int months) {
  if (months == 1) return 'كل شهر';
  if (months == 2) return 'كل شهرين';
  return 'كل $months شهور';
}

Future<void> _shoot(WidgetTester tester, String name, Widget screen) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: false),
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    // A Material ancestor: without one Flutter paints every run with the
    // yellow debug underline, and the picture would be of the warning.
    home: Material(
      color: const Color(0xFF000000),
      child: Directionality(textDirection: TextDirection.rtl, child: screen),
    ),
  ));
  await tester.pumpAndSettle();
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/visual/$name.png'));
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 2));
}

// ===========================================================================
// Direction A - CINEMA: full black, red light, very wide italic display type.
// The screen behaves like a fight poster: one huge number, hairlines instead of
// cards, and the name set as the headline of the page.
// ===========================================================================
class _A {
  static const bg = Color(0xFF050505);
  static const red = Color(0xFFE6171F);
  static const ink = Color(0xFFFFFFFF);
  static const dim = Color(0xFF8C8C8C);

  static const label = TextStyle(
    fontFamily: 'Inter',
    fontSize: 9.5,
    letterSpacing: 3.4,
    color: dim,
    fontWeight: FontWeight.w600,
    fontFamilyFallback: ['Cairo'],
  );

  /// Arabic never takes the display face: Barlow has no Arabic glyphs and its
  /// italic slant tears the joins apart.
  static const displayAr = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 34,
    // No forced line height: a tight one clips the Arabic descenders.
    fontWeight: FontWeight.w700,
    color: ink,
  );

  static TextStyle headline(String text, double size) => _isLatin(text)
      ? display.copyWith(fontSize: size)
      : displayAr.copyWith(fontSize: size * 0.64);

  static const display = TextStyle(
    fontFamily: 'BarlowCondensed',
    fontFamilyFallback: ['Cairo'],
    fontSize: 62,
    height: 0.88,
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.2,
    color: ink,
  );

  static const name = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: ink,
  );

  static const meta = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 12,
    height: 1.5,
    color: dim,
  );

  static Widget glow(Widget child) => Container(
        color: bg,
        child: Stack(
          children: [
          Positioned(
            top: -180,
            right: -120,
            child: Container(
              width: 460,
              height: 420,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  Color(0x66E6171F),
                  Color(0x22E6171F),
                  Color(0x00000000),
                ], stops: [0, 0.45, 1]),
              ),
            ),
          ),
            child,
          ],
        ));

  static Widget page({required List<Widget> children}) => Container(
        color: Colors.transparent,
        child: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        ),
      );

  static Widget rule({double opacity = 0.12}) =>
      Container(height: 1, color: Colors.white.withValues(alpha: opacity));

  static Widget clients(List<CoachClient> clients) {
    final sessions = clients.fold<int>(0, (sum, c) => sum + c.sessionsThisWeek);
    return glow(page(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('ROSTER', style: label),
            const SizedBox(height: 10),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${clients.length}', style: display.copyWith(fontSize: 76)),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('لاعب تحت إشرافك', style: name.copyWith(fontSize: 14)),
                    const SizedBox(height: 3),
                    Text('${_sessions(sessions)} هذا الأسبوع', style: meta),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 18),
            Container(width: 54, height: 2, color: red),
          ]),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.zero,
            itemCount: clients.length,
            separatorBuilder: (_, __) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: rule(),
            ),
            itemBuilder: (_, i) {
              final c = clients[i];
              return Padding(
                padding: const EdgeInsets.fromLTRB(22, 17, 22, 17),
                child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  SizedBox(
                    width: 42,
                    child: Text(
                      (i + 1).toString().padLeft(2, '0'),
                      style: display.copyWith(fontSize: 24, color: red),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_clientName(c), style: name),
                        const SizedBox(height: 4),
                        Text(_programTitle(c), style: meta),
                        if (_programWeek(c) != null)
                          Text(_programWeek(c)!,
                              style: meta.copyWith(fontSize: 10.5)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${c.sessionsThisWeek}',
                          style: display.copyWith(fontSize: 26)),
                      Text('جلسات', style: meta.copyWith(fontSize: 10.5)),
                    ],
                  ),
                ]),
              );
            },
          ),
        ),
      ]));
  }

  static Widget plans(List<CoachPlan> plans) {
    final offered = plans.where((p) => p.isActive).toList();
    return glow(page(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('TIERS', style: label),
            const SizedBox(height: 8),
            Text('الخطط', style: headline('الخطط', 54)),
            const SizedBox(height: 14),
            Container(width: 54, height: 2, color: red),
          ]),
        ),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.zero,
            itemCount: offered.length,
            separatorBuilder: (_, __) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: rule(),
            ),
            itemBuilder: (_, i) {
              final p = offered[i];
              return Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 3, height: 62, color: red),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_planName(p), style: name.copyWith(fontSize: 19)),
                        const SizedBox(height: 5),
                        Text(
                          p.features.isEmpty
                              ? _interval(p.intervalMonths)
                              : p.features.first,
                          style: meta,
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic, children: [
                    Text(_money(p.priceCents),
                        style: display.copyWith(fontSize: 40, letterSpacing: -1)),
                    const SizedBox(width: 4),
                    Text('ج.م', style: meta.copyWith(fontSize: 12)),
                  ]),
                ]),
              );
            },
          ),
        ),
      ]));
  }

  static Widget detail(ClientDetail detail) {
    final c = detail.client;
    final target = detail.targets.approved;
    return glow(page(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('CLIENT', style: label),
            const SizedBox(height: 10),
            Text(_clientName(c), style: headline(_clientName(c), 50)),
            const SizedBox(height: 10),
            Text(_programTitle(c), style: meta),
            if (_programWeek(c) != null)
              Text(_programWeek(c)!, style: meta.copyWith(fontSize: 10.5)),
            const SizedBox(height: 18),
            Row(children: [
              _statA('${c.sessionsThisWeek}', 'هذا الأسبوع'),
              _statA('${c.programWeek ?? 1}', 'الأسبوع'),
              _statA(target == null ? '—' : _count(target.energyKcal), 'سعرة'),
            ]),
            const SizedBox(height: 16),
            Container(width: 54, height: 2, color: red),
          ]),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            children: [
              Text('الجلسات القادمة',
                  style: displayAr.copyWith(fontSize: 15, height: 1.3)),
              const SizedBox(height: 10),
              if (detail.upcoming.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('لا توجد جلسات مجدولة', style: meta),
                ),
              for (final a in detail.upcoming.take(5))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(children: [
                    Container(
                        width: 7,
                        height: 7,
                        decoration:
                            const BoxDecoration(color: red, shape: BoxShape.circle)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(a.titleAr?.trim().isNotEmpty == true
                          ? a.titleAr!.trim()
                          : a.title,
                          style: name.copyWith(fontSize: 15)),
                    ),
                    Text('${_day(a.scheduledFor)} · ${_clock(a.scheduledFor)}',
                        style: meta.copyWith(fontSize: 11)),
                  ]),
                ),
            ],
          ),
        ),
      ]));
  }

  static Widget _statA(String value, String label) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: display.copyWith(fontSize: 30)),
          const SizedBox(height: 2),
          Text(label, style: meta.copyWith(fontSize: 10.5)),
        ]),
      );
}

// ===========================================================================
// Direction B - PRIVATE CLUB: calm and editorial. Warm charcoal, ivory type,
// air instead of cards, one hairline doing the work a box would do.
// ===========================================================================
class _B {
  static const bg = Color(0xFF0B0A09);
  static const ink = Color(0xFFEFE8DD);
  static const dim = Color(0xFF8A8278);
  static const accent = Color(0xFFB3261E);

  static const label = TextStyle(
    fontFamily: 'Inter',
    fontSize: 9,
    letterSpacing: 4.2,
    color: dim,
    fontWeight: FontWeight.w600,
    fontFamilyFallback: ['Cairo'],
  );

  static const name = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: ink,
  );

  static const body = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 12,
    height: 1.6,
    color: dim,
  );

  static const figure = TextStyle(
    fontFamily: 'Inter',
    fontSize: 27,
    fontWeight: FontWeight.w600,
    color: ink,
    letterSpacing: -0.6,
    fontFamilyFallback: ['Cairo'],
  );

  static Widget rule() => Container(height: 1, color: ink.withValues(alpha: 0.09));

  static Widget page(List<Widget> children) => Container(
        color: bg,
        child: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        ),
      );

  static Widget header(String latin, String arabic, {String? note}) => Padding(
        padding: const EdgeInsets.fromLTRB(26, 30, 26, 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(latin, style: label),
          const SizedBox(height: 12),
          Text(arabic,
              style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: ink)),
          if (note != null) ...[
            const SizedBox(height: 8),
            Text(note, style: body),
          ],
        ]),
      );

  static Widget clients(List<CoachClient> clients) => page([
        header('MEMBERS', 'الأعضاء',
            note: '${_members(clients.length)} · قائمة اليوم'),
        rule(),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.zero,
            itemCount: clients.length,
            separatorBuilder: (_, __) =>
                Padding(padding: const EdgeInsets.only(right: 26), child: rule()),
            itemBuilder: (_, i) {
              final c = clients[i];
              return Padding(
                padding: const EdgeInsets.fromLTRB(26, 20, 26, 20),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_clientName(c), style: name),
                        const SizedBox(height: 6),
                        Text(_programTitle(c), style: body),
                        if (_programWeek(c) != null)
                          Text(_programWeek(c)!,
                              style: body.copyWith(fontSize: 11)),
                        if (c.nextSessionOn != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'القادمة ${_day(c.nextSessionOn!)} · ${_clock(c.nextSessionOn!)}',
                            style: body.copyWith(fontSize: 11),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('${c.sessionsThisWeek}', style: figure),
                    const SizedBox(height: 2),
                    Text('جلسات', style: body.copyWith(fontSize: 10)),
                  ]),
                ]),
              );
            },
          ),
        ),
      ]);

  static Widget plans(List<CoachPlan> plans) {
    final offered = plans.where((p) => p.isActive).toList();
    return page([
      header('TIERS', 'الخطط', note: 'الأسعار التي يراها العميل'),
      rule(),
      Expanded(
        child: ListView.separated(
          padding: EdgeInsets.zero,
          itemCount: offered.length,
          separatorBuilder: (_, __) =>
              Padding(padding: const EdgeInsets.only(right: 26), child: rule()),
          itemBuilder: (_, i) {
            final p = offered[i];
            return Padding(
              padding: const EdgeInsets.fromLTRB(26, 22, 26, 22),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(_planName(p), style: name)),
                  Text('${_money(p.priceCents)} ج.م',
                      style: figure.copyWith(fontSize: 22)),
                ]),
                const SizedBox(height: 8),
                Text(_interval(p.intervalMonths),
                    style: body.copyWith(fontSize: 11)),
                if (p.features.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  for (final f in p.features.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(children: [
                        Container(width: 3, height: 3, color: accent),
                        const SizedBox(width: 8),
                        Expanded(child: Text(f, style: body.copyWith(fontSize: 11.5))),
                      ]),
                    ),
                ],
              ]),
            );
          },
        ),
      ),
    ]);
  }

  static Widget detail(ClientDetail detail) {
    final c = detail.client;
    final target = detail.targets.approved;
    Widget row(String key, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(children: [
            SizedBox(width: 96, child: Text(key, style: body.copyWith(fontSize: 11))),
            Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13.5,
                      color: ink,
                      fontWeight: FontWeight.w600)),
            ),
          ]),
        );

    return page([
      header('CLIENT', _clientName(c), note: _programTitle(c)),
      rule(),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(26, 18, 26, 18),
          children: [
            row('الخطة', c.planNameIn(true) ?? '—'),
            rule(),
            row(
                'الأسبوع',
                c.programWeeks == null
                    ? '—'
                    : '${c.programWeek ?? 1} من ${c.programWeeks}'),
            rule(),
            row('الجلسات هذا الأسبوع', '${c.sessionsThisWeek}'),
            rule(),
            row('السعرات اليومية',
                target == null ? 'لم تُحدَّد بعد' : '${_count(target.energyKcal)} سعرة'),
            rule(),
            row('البروتين',
                target == null ? 'لم يُحدَّد بعد' : '${target.proteinG} جرام'),
            rule(),
            const SizedBox(height: 26),
            const Text('SCHEDULE', style: label),
            const SizedBox(height: 12),
            if (detail.upcoming.isEmpty)
              const Text('لا توجد جلسات مجدولة', style: body),
            for (final a in detail.upcoming.take(4))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(children: [
                  Expanded(
                    child: Text(
                        a.titleAr?.trim().isNotEmpty == true
                            ? a.titleAr!.trim()
                            : a.title,
                        style: name.copyWith(fontSize: 14)),
                  ),
                  Text('${_day(a.scheduledFor)} · ${_clock(a.scheduledFor)}',
                      style: body.copyWith(fontSize: 11)),
                ]),
              ),
          ],
        ),
      ),
    ]);
  }
}

// ===========================================================================
// Direction C - CARD DECK: objects with depth. Soft top light, big rounded
// cards that overlap a little, the active one carrying a red rim.
// ===========================================================================
class _C {
  static const bg = Color(0xFF08080A);
  static const surface = Color(0xFF16161B);
  static const ink = Color(0xFFF5F5F7);
  static const dim = Color(0xFF9A9AA6);
  static const red = Color(0xFFE6171F);

  static const label = TextStyle(
    fontFamily: 'Inter',
    fontSize: 9.5,
    letterSpacing: 2.6,
    color: dim,
    fontWeight: FontWeight.w600,
    fontFamilyFallback: ['Cairo'],
  );

  static const labelAr = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: dim,
  );

  static const name = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: ink,
  );

  static const body = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 12,
    height: 1.55,
    color: dim,
  );

  static Widget page(List<Widget> children) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF121216), bg],
          ),
        ),
        child: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        ),
      );

  static Widget card({required Widget child, bool active = false}) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1B1B21), surface],
          ),
          border: Border.all(
            color: active ? red.withValues(alpha: 0.55) : Colors.white.withValues(alpha: 0.06),
            width: active ? 1.2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.55),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
            if (active)
              BoxShadow(color: red.withValues(alpha: 0.16), blurRadius: 30, spreadRadius: -6),
          ],
        ),
        child: child,
      );

  static Widget avatar(String name, {double size = 46, bool ring = false}) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A2A31), Color(0xFF17171B)],
          ),
          border: Border.all(
            color: ring ? red.withValues(alpha: 0.7) : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Text(
          _initial(name),
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: size * 0.36,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
        ),
      );

  static Widget chip(String text, {bool hot = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: hot ? red.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
              color: hot ? red.withValues(alpha: 0.35) : Colors.white.withValues(alpha: 0.07)),
        ),
        child: Text(text,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: hot ? const Color(0xFFFF8A8E) : dim,
            )),
      );

  static Widget clients(List<CoachClient> clients) => page([
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 14),
          child: Row(children: [
            const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ROSTER', style: label),
                    SizedBox(height: 6),
                    Text('عملاؤك',
                        style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: ink)),
                  ]),
            ),
            chip(_members(clients.length), hot: true),
          ]),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            itemCount: clients.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final c = clients[i];
              return card(
                active: i == 0,
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      avatar(_clientName(c), ring: i == 0),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_clientName(c), style: name),
                            const SizedBox(height: 3),
                            Text(_programTitle(c),
                                style: body.copyWith(fontSize: 11.5)),
                            if (_programWeek(c) != null)
                              Text(_programWeek(c)!,
                                  style: body.copyWith(fontSize: 10.5)),
                          ],
                        ),
                      ),
                    ]),
                    const SizedBox(height: 13),
                    Row(children: [
                      chip('${_sessions(c.sessionsThisWeek)} هذا الأسبوع'),
                      const SizedBox(width: 7),
                      if (c.nextSessionOn != null)
                        chip('${_day(c.nextSessionOn!)} ${_clock(c.nextSessionOn!)}'),
                    ]),
                  ]),
                ),
              );
            },
          ),
        ),
      ]);

  static Widget plans(List<CoachPlan> plans) {
    final offered = plans.where((p) => p.isActive).toList();
    return page([
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 24, 20, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('TIERS', style: label),
          SizedBox(height: 6),
          Text('خطط العضوية',
              style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: ink)),
        ]),
      ),
      Expanded(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          itemCount: offered.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            final p = offered[i];
            return card(
              active: i == offered.length - 1,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text(_planName(p), style: name.copyWith(fontSize: 18)),
                    ),
                    chip(_interval(p.intervalMonths)),
                  ]),
                  const SizedBox(height: 12),
                  Row(crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic, children: [
                    Text(_money(p.priceCents),
                        style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: ink,
                            letterSpacing: -1)),
                    const SizedBox(width: 5),
                    Text('ج.م', style: body.copyWith(fontSize: 12)),
                  ]),
                  if (p.features.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    for (final f in p.features.take(3))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(children: [
                          Container(
                              width: 4,
                              height: 4,
                              decoration:
                                  const BoxDecoration(color: red, shape: BoxShape.circle)),
                          const SizedBox(width: 8),
                          Expanded(child: Text(f, style: body.copyWith(fontSize: 11.5))),
                        ]),
                      ),
                  ],
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  }

  static Widget detail(ClientDetail detail) {
    final c = detail.client;
    final target = detail.targets.approved;
    Widget stat(String value, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(value,
                  style: const TextStyle(
                      fontFamily: 'Inter',
                      fontFamilyFallback: ['Cairo'],
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: ink,
                      letterSpacing: -0.5)),
              const SizedBox(height: 2),
              Text(label, style: body.copyWith(fontSize: 10)),
            ]),
          ),
        );

    return page([
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          children: [
            card(
              active: true,
              child: Padding(
                padding: const EdgeInsets.all(17),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    avatar(_clientName(c), size: 54, ring: true),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_clientName(c), style: name.copyWith(fontSize: 19)),
                          const SizedBox(height: 4),
                          Text(_programTitle(c),
                              style: body.copyWith(fontSize: 11.5)),
                          if (_programWeek(c) != null)
                            Text(_programWeek(c)!,
                                style: body.copyWith(fontSize: 10.5)),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  Row(children: [
                    chip(c.planNameIn(true) ?? 'بدون خطة', hot: true),
                    const SizedBox(width: 7),
                    chip('${_sessions(c.sessionsThisWeek)} هذا الأسبوع'),
                  ]),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              stat('${c.sessionsThisWeek}', 'جلسات الأسبوع'),
              const SizedBox(width: 10),
              stat(
                  c.programWeeks == null
                      ? '—'
                      : '${c.programWeek ?? 1} من ${c.programWeeks}',
                  'الأسبوع'),
              const SizedBox(width: 10),
              stat(target == null ? '—' : _count(target.energyKcal), 'سعرة'),
            ]),
            const SizedBox(height: 20),
            const Text('الجلسات القادمة', style: labelAr),
            const SizedBox(height: 10),
            if (detail.upcoming.isEmpty)
              card(
                child: const Padding(
                  padding: EdgeInsets.all(15),
                  child: Text('لا توجد جلسات مجدولة', style: body),
                ),
              ),
            for (final a in detail.upcoming.take(4))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                    child: Row(children: [
                      Container(
                          width: 8,
                          height: 8,
                          decoration:
                              const BoxDecoration(color: red, shape: BoxShape.circle)),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                            a.titleAr?.trim().isNotEmpty == true
                                ? a.titleAr!.trim()
                                : a.title,
                            style: name.copyWith(fontSize: 14)),
                      ),
                      Text('${_day(a.scheduledFor)} · ${_clock(a.scheduledFor)}',
                          style: body.copyWith(fontSize: 10.5)),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      ),
    ]);
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
    _token = File('/tmp/coach_tok.txt').readAsStringSync().trim();
    expect(_token, isNotEmpty, reason: 'the coach token must be on disk');
  });

  testWidgets('A clients', (tester) async {
    await _shoot(tester, 'a-clients', _A.clients(await liveClients(tester)));
  });

  testWidgets('A plans', (tester) async {
    await _shoot(tester, 'a-plans', _A.plans(await livePlans(tester)));
  });

  testWidgets('A detail', (tester) async {
    await _shoot(tester, 'a-detail', _A.detail(await liveDetail(tester)));
  });

  testWidgets('B clients', (tester) async {
    await _shoot(tester, 'b-clients', _B.clients(await liveClients(tester)));
  });

  testWidgets('B plans', (tester) async {
    await _shoot(tester, 'b-plans', _B.plans(await livePlans(tester)));
  });

  testWidgets('B detail', (tester) async {
    await _shoot(tester, 'b-detail', _B.detail(await liveDetail(tester)));
  });

  testWidgets('C clients', (tester) async {
    await _shoot(tester, 'c-clients', _C.clients(await liveClients(tester)));
  });

  testWidgets('C plans', (tester) async {
    await _shoot(tester, 'c-plans', _C.plans(await livePlans(tester)));
  });

  testWidgets('C detail', (tester) async {
    await _shoot(tester, 'c-detail', _C.detail(await liveDetail(tester)));
  });
}
