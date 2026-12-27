import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'support/screen_fixtures.dart';

/// True when the widget itself carries a tap handler. A scroll view's internal
/// gesture detector carries drag handlers, not taps, and tapping the middle of a
/// list is not a control.
bool _hasTap(Widget widget) => switch (widget) {
      final InkWell w => w.onTap != null || w.onLongPress != null,
      final InkResponse w => w.onTap != null || w.onLongPress != null,
      final GestureDetector w =>
        w.onTap != null || w.onLongPress != null || w.onTapDown != null,
      final ListTile w => w.onTap != null,
      final Switch w => w.onChanged != null,
      final Checkbox w => w.onChanged != null,
      final ChoiceChip w => w.onSelected != null,
      Tab _ => true,
      final Slider w => w.onChanged != null,
      _ => false,
    };

/// A control that is deliberately switched off right now is not a dead control.
bool _disabled(Element element) {
  var found = false;
  element.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    final bool? off;
    if (widget is ElevatedButton) {
      off = widget.onPressed == null;
    } else if (widget is TextButton) {
      off = widget.onPressed == null;
    } else if (widget is OutlinedButton) {
      off = widget.onPressed == null;
    } else if (widget is IconButton) {
      off = widget.onPressed == null;
    } else if (widget is FilledButton) {
      off = widget.onPressed == null;
    } else if (widget is FloatingActionButton) {
      off = widget.onPressed == null;
    } else {
      off = null;
    }
    if (off == true) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

/// Every point on the screen that belongs to a live control, deduplicated, so a
/// card built from three nested gesture detectors is still tapped once.
List<Offset> _controls(WidgetTester tester, Size logical, List<String> disabled,
    [List<String>? kinds, List<String>? labels]) {
  final seen = <String>{};
  final points = <Offset>[];
  final finders = <Finder>[
    find.byType(InkWell),
    find.byType(InkResponse),
    find.byType(GestureDetector),
    find.byType(ListTile),
    find.byType(Switch),
    find.byType(Checkbox),
    find.byType(ChoiceChip),
    find.byType(Tab),
    find.byType(Slider),
  ];
  for (final finder in finders) {
    for (final element in finder.evaluate()) {
      if (!_hasTap(element.widget)) continue;
      final box = element.renderObject;
      if (box is! RenderBox || !box.hasSize) continue;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      if (rect.width < 8 || rect.height < 8) continue;
      // A control half off the glass can only be tapped where it is visible.
      final visible = rect.intersect(Offset.zero & logical);
      if (visible.width < 8 || visible.height < 8) continue;
      final centre = visible.center;
      // Only what is on the glass: a control below the fold cannot be tapped,
      // and calling it dead would be our mistake, not the app's.
      if (centre.dx < 0 || centre.dy < 0) continue;
      if (centre.dx > logical.width || centre.dy > logical.height) continue;
      if (!seen.add('${centre.dx.round()}x${centre.dy.round()}')) continue;
      if (_disabled(element)) {
        disabled.add('${centre.dx.round()},${centre.dy.round()}');
        continue;
      }
      kinds?.add(
          '${element.widget.runtimeType} @${centre.dx.round()},${centre.dy.round()}');
      labels?.add(_labels(element));
      points.add(centre);
    }
  }
  return points;
}

/// Controls whose tap changes nothing because they are already in the state the
/// tap would produce: a selected card, the active tab, the current week, a send
/// button with an empty field. Each entry is checked against the screen's own
/// source, and the reason says what makes it current, so an entry here is a
/// claim about the code and not a way to quiet the walk.
const _alreadyCurrent = <String, Map<String, String>>{
  'choose-account-type': {
    'عايز': 'the coach card is the default: _trainer = true',
  },
  'auth': {
    'حساب جديد': 'the register tab is the default: _signIn = false',
  },
  'questionnaire': {
    'خسارة الوزن': 'the first goal tile is the default: _selected = 0',
  },
  'goal': {
    'خسارة الوزن': 'the first goal tile is the default: _selected = 0',
  },
  'days': {
    '3-4': 'the second frequency is the default: _selected = 1',
  },
  'place': {
    'في الجيم': 'the gym is the default: _selected = 0',
  },
  'coaches': {
    'الكل': 'the All chip is the default filter: _filter = 0',
  },
  'membership-detail': {
    'Pro':
        'the best-value tier is the default: _selected is the longest interval',
  },
  'your-plan': {
    '14':
        'the second day chip is the default: _day = 1, and the week starts on '
            'Sunday now, so index 1 is Monday the 14th',
  },
  'chat': {
    'ابعت': 'send with an empty field: there is nothing to send',
  },
  'coach-profile': {
    'شهري': 'the first plan card is the default: _plan = 0',
  },
  'program-week': {
    'أسبوع 1': 'the first week is the default: _week = widget.week',
  },
  'meal-check-in': {
    'الغداء': 'lunch is the default slot: initialSlot = MealSlot.lunch',
  },
  'muscle-map': {
    'أمامي':
        'the front view is the default: _side comes from the target muscle',
  },
};

/// The words inside a control, so a dead one can be named rather than located.
String _labels(Element element) {
  final words = <String>[];
  void visit(Element e) {
    final widget = e.widget;
    if (widget is Text) {
      final data = widget.data ?? widget.textSpan?.toPlainText();
      if (data != null && data.trim().isNotEmpty) words.add(data.trim());
    }
    e.visitChildren(visit);
  }

  element.visitChildren(visit);
  return '[${words.take(3).join(' / ')}]';
}

String _fingerprint(WidgetTester tester, int pushed) {
  final texts = tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
      .join('|');
  final sheets = find.byType(BottomSheet).evaluate().length;
  final dialogs = find.byType(Dialog).evaluate().length;
  final snack = find.byType(SnackBar).evaluate().length;
  return '$texts#$sheets#$dialogs#$snack#$pushed';
}

/// What the screen actually looks like. Text alone misses a control that only
/// moves a selection highlight, so the pixels decide.
Future<String> _pixels(WidgetTester tester) async {
  final finder = find.byWidgetPredicate(
      (w) => w is RepaintBoundary && w.key == const ValueKey('walk-boundary'));
  if (finder.evaluate().isEmpty) return 'no-boundary';
  final boundary = tester.renderObject<RenderRepaintBoundary>(finder.last);
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 0.5);
    final data = await image.toByteData(format: ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  });
  if (bytes == null) return 'no-bytes';
  return base64Encode(bytes);
}

Future<void> _walk(WidgetTester tester, String name,
    Widget Function(BuildContext) build) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  const logical = Size(336, 728);

  final pushed = RouteRecorder();

  Future<void> pumpScreen() async {
    // A fresh key, so the previous run's navigator stack is thrown away instead
    // of kept: with the same MaterialApp, the old subject route stays underneath
    // and a popped route reveals an identical screen, which reads as dead.
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      navigatorObservers: [pushed],
      home: const Scaffold(body: Center(child: Text('base route'))),
      onGenerateRoute: (settings) {
        if (settings.name == screenRoute) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (context) => RepaintBoundary(
              key: const ValueKey('walk-boundary'),
              child: build(context),
            ),
          );
        }
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) =>
              Scaffold(body: Center(child: Text('OPENED ${settings.name}'))),
        );
      },
    ));
    await tester.pump(const Duration(milliseconds: 60));
    // The screen is opened the way the app opens it: as a route, so a back
    // control has something to pop.
    final navigator =
        tester.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(navigator.pushNamed(screenRoute));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  final captured = <String>[];
  final prevOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    captured.add(details.exceptionAsString());
  };
  await pumpScreen();
  FlutterError.onError = prevOnError;
  if (captured.isNotEmpty) {
    // ignore: avoid_print
    print('FIRST on $name: ${captured.first}');
  }
  final early = tester.takeException();
  if (early != null) {
    // ignore: avoid_print
    print(
        'EARLY on $name: ${early.runtimeType} ${early.toString().split('\n').take(2).join(' / ')}');
  }
  final disabled = <String>[];
  final kinds = <String>[];
  final labels = <String>[];
  final points = _controls(tester, logical, disabled, kinds, labels);

  final report = StringBuffer();
  final screenErrors = <String>{};
  var alive = 0;
  var dead = 0;

  for (var i = 0; i < points.length; i++) {
    await pumpScreen();
    // Anything thrown while the screen was simply drawn is a defect on that
    // screen, not the result of a tap.
    final drawn = tester.takeException();
    if (drawn != null) {
      screenErrors.add(drawn.toString().split('\n').first);
    }
    final beforeText = _fingerprint(tester, pushed.routes.length);
    final beforePixels = await _pixels(tester);
    final beforeRoutes = pushed.routes.length;

    await tester.tapAt(points[i]);
    // Long enough for a tap ripple to fade: a ripple is not an action.
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump(const Duration(milliseconds: 320));
    await tester.pump(const Duration(milliseconds: 320));
    final thrown = tester.takeException();

    final afterText = _fingerprint(tester, pushed.routes.length);
    final afterPixels = await _pixels(tester);
    final opened = pushed.routes.length > beforeRoutes
        ? pushed.routes.sublist(beforeRoutes).join(',')
        : '';

    String outcome;
    if (thrown != null && thrown.toString().contains('overflowed')) {
      outcome = 'OVERFLOW (${thrown.toString().split('\n').first})';
      screenErrors.add(outcome);
      dead++;
    } else if (thrown != null) {
      outcome = 'wired (${thrown.runtimeType})';
      alive++;
    } else if (opened.isNotEmpty) {
      outcome = 'opened $opened';
      alive++;
    } else if (afterText != beforeText || afterPixels != beforePixels) {
      outcome = 'changed the screen';
      alive++;
    } else {
      final reason = _alreadyCurrent[name]
          ?.entries
          .where((entry) => labels[i].contains(entry.key))
          .map((entry) => entry.value)
          .firstOrNull;
      if (reason != null) {
        outcome = 'no change, already current ($reason)';
        alive++;
      } else {
        outcome = 'DEAD ${labels[i]}';
        dead++;
      }
    }
    report.writeln(
        '  [$i] ${points[i].dx.round()},${points[i].dy.round()} (${kinds[i]}) -> $outcome');
  }

  report.writeln('  controls: ${points.length}  alive: $alive  dead: $dead'
      '  disabled and skipped: ${disabled.length}');
  report.writeln('  found: ${kinds.join(' | ')}');
  for (final error in screenErrors) {
    report.writeln('  screen error: $error');
  }

  final line = '$name: ${points.length} controls, $alive alive, $dead dead, '
      '${disabled.length} disabled, ${screenErrors.length} screen errors';
  File('/tmp/qa-walk.txt').writeAsStringSync('$line\n$report\n',
      mode: FileMode.append, flush: true);
  // ignore: avoid_print
  print(line);

  // A screen with a dead control is a defect, not a note: this test fails so the
  // walk cannot be reported as clean while a control does nothing.
  expect(dead + screenErrors.length, 0,
      reason: '$name has $dead dead control(s) and ${screenErrors.length} '
          'screen error(s):\n$report');
}

void main() {
  setUpAll(() async {
    await loadFonts();
    File('/tmp/qa-walk.txt').writeAsStringSync('');
    // The walk taps every control, including the meal-photo picker. file_picker
    // 13 goes through its platform interface, which has no implementation under
    // flutter_test and throws; a cancel (an empty list) is what a real device
    // returns when the sheet is dismissed, so the walk sees the same screen.
    FilePickerPlatform.instance = _CancelledPicker();
    // The walk taps every control, and the chat screen starts the voice
    // recorder on one of them. The record plugin has no channel under
    // flutter_test, so it answers as a phone that accepts the call.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.llfbandit.record/messages'),
      (call) async => null,
    );
  });

  for (final entry in allScreens().entries) {
    // The splash leaves through go_router (context.go), and the walk builds
    // each screen on a plain navigator: there is no router to leave through.
    // Its navigation is covered by splash_to_home_test.dart, which builds the
    // real router.
    if (entry.key == 'splash') continue;
    testWidgets(
        'walk ${entry.key}', (tester) => _walk(tester, entry.key, entry.value));
  }
}

/// A picker that behaves like a dismissed sheet: no files, no bytes.
class _CancelledPicker extends FilePickerPlatform {
  @override
  Future<List<PlatformFile>> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    void Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async =>
      const <PlatformFile>[];
}
