import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/features/coach_onboarding/data/datasources/coach_application_remote_data_source.dart';
import 'package:gym_app/features/coach_onboarding/data/repositories/coach_application_repository_impl.dart';
import 'package:gym_app/features/coach_onboarding/domain/entities/coach_application.dart';
import 'package:gym_app/features/coach_onboarding/domain/usecases/submit_coach_application.dart';
import 'package:gym_app/features/coach_onboarding/presentation/coach_application_controller.dart';
import 'package:gym_app/features/notifications/data/datasources/local_notification_gateway.dart';
import 'package:gym_app/features/notifications/data/datasources/notifications_gateway.dart';
import 'package:gym_app/features/notifications/data/repositories/notification_presenter_impl.dart';
import 'package:gym_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:gym_app/features/notifications/domain/entities/app_notification.dart';
import 'package:gym_app/features/notifications/domain/repositories/notification_presenter.dart';
import 'package:gym_app/features/notifications/presentation/notification_copy.dart';
import 'package:gym_app/features/notifications/presentation/notifications_controller.dart';
import 'package:gym_app/features/notifications/presentation/widgets/notification_announcer.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// The permission ask and the line on the shade, without a phone.
///
/// What matters here: the ask follows something the app actually saved, a row
/// that arrives while the app is open is announced once, and the list he
/// already had is never announced at all.

class _Gateway implements NotificationsGateway {
  _Gateway(this.rows);

  List<Map<String, dynamic>> rows;
  final StreamController<List<Map<String, dynamic>>> live = StreamController();

  void close() => live.close();

  @override
  Future<List<Map<String, dynamic>>> selectRows() async => rows;

  @override
  Stream<List<Map<String, dynamic>>> watchRows() => live.stream;

  @override
  Future<void> updateReadAt(String id, DateTime at) async {}

  @override
  Future<void> upsertDeviceToken({
    required String userId,
    required String token,
    required String platform,
  }) async {}

  @override
  Future<void> deleteDeviceToken(String token) async {}
}

Map<String, dynamic> row(String id, {String? readAt}) => {
      'id': id,
      'kind': 'application_approved',
      'title': 'English fallback',
      'body': null,
      'application_id': null,
      'subscription_id': null,
      'read_at': readAt,
      'created_at': '2026-12-14T00:00:0${id}Z',
    };

class _RecordingPresenter implements NotificationPresenter {
  int asks = 0;
  final List<String> shown = [];
  final List<(String, String, String?)> lines = [];

  @override
  Future<bool> ensurePermission() async {
    asks++;
    return true;
  }

  @override
  Future<bool> present({
    required String id,
    required String title,
    String? body,
  }) async {
    shown.add(id);
    lines.add((id, title, body));
    return true;
  }
}

class _SilentSource implements CoachApplicationRemoteDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) async {}
}

const _complete = CoachApplication(
  fullName: 'Ahmed Khaled',
  email: 'ahmed@example.com',
  phone: '01023117751',
  country: 'Egypt',
  specialities: ['Strength'],
  yearsExperience: 6,
  bio: 'Ten years coaching.',
  verificationPath: 'user/doc.pdf',
);

/// Lets the controller's stream listener run.
Future<void> settle() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  group('a row that lands while the app is open', () {
    test('the list he already had is not news', () async {
      final gateway = _Gateway([row('1')]);
      final controller =
          NotificationsController(repository: NotificationsRepositoryImpl(gateway));
      await controller.load();
      controller.watch();

      // The feed's first snapshot is the list the screen is already showing.
      gateway.live.add([row('1')]);
      await settle();

      expect(controller.takeArrivals(), isEmpty);
      gateway.close();
    });

    test('a new unread row is announced once, and only once', () async {
      final gateway = _Gateway([row('1')]);
      final controller =
          NotificationsController(repository: NotificationsRepositoryImpl(gateway));
      await controller.load();
      controller.watch();
      gateway.live.add([row('1')]);
      await settle();

      gateway.live.add([row('2'), row('1')]);
      await settle();

      final arrivals = controller.takeArrivals();
      expect(arrivals.map((n) => n.id), ['2']);
      // Taken, not read: a second rebuild does not put the same line up again.
      expect(controller.takeArrivals(), isEmpty);
      gateway.close();
    });

    test('a row that was already read is not announced', () async {
      final gateway = _Gateway([row('1')]);
      final controller =
          NotificationsController(repository: NotificationsRepositoryImpl(gateway));
      await controller.load();
      controller.watch();
      gateway.live.add([row('1')]);
      await settle();

      gateway.live.add([row('2', readAt: '2026-12-14T01:00:00Z'), row('1')]);
      await settle();

      expect(controller.takeArrivals(), isEmpty);
      gateway.close();
    });
  });

  group('the announcer', () {
    testWidgets('hands a live row to the phone in his own language',
        (tester) async {
      final gateway = _Gateway([row('1')]);
      final controller =
          NotificationsController(repository: NotificationsRepositoryImpl(gateway));
      await controller.load();
      final presenter = _RecordingPresenter();

      await tester.pumpWidget(MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: NotificationAnnouncer(
          controller: controller,
          presenter: presenter,
          child: const Scaffold(body: SizedBox()),
        ),
      ));
      await tester.pump();

      gateway.live.add([row('1')]);
      await tester.pump();
      // The first snapshot is what the screen already has.
      expect(presenter.lines, isEmpty);

      gateway.live.add([row('2'), row('1')]);
      await tester.pump();
      await tester.pump();

      expect(presenter.lines.map((l) => l.$1), ['2']);
      // An Arabic reader gets the app's own Arabic line, not the row's English
      // fallback.
      expect(presenter.lines.single.$2, isNot('English fallback'));
      expect(presenter.lines.single.$2, contains('مدرب'));
      gateway.close();
    });
  });

  group('a message the admin wrote', () {
    AppNotification message({String? body}) => AppNotification(
          id: 'a-1',
          kind: NotificationKind.announcement,
          title: 'English fallback',
          body: body,
          createdAt: DateTime.utc(2026, 12, 14, 8),
        );

    test('parses as its own kind and is not a decision', () {
      expect(NotificationKind.parse('announcement'),
          NotificationKind.announcement);
      expect(NotificationKind.announcement.isDecision, isFalse);
    });

    test('shows the app heading and the admin text as written', () async {
      final l = await AppLocalizations.delegate.load(const Locale('ar'));
      final copy = NotificationCopy.of(l, message(body: 'التمرين بكرة الساعة 7'));

      // The heading is the app's own words in his language, not a row column.
      expect(copy.title, l.notifAnnouncementTitle);
      expect(copy.title, isNot('English fallback'));
      // The message itself is untouched, exactly as the admin typed it.
      expect(copy.body, 'التمرين بكرة الساعة 7');
    });

    test('a row with no body still shows the text it does carry', () async {
      final l = await AppLocalizations.delegate.load(const Locale('en'));
      final copy = NotificationCopy.of(l, message());

      expect(copy.body, 'English fallback');
    });
  });

  group('the permission ask', () {
    test('follows a saved application', () async {
      final presenter = _RecordingPresenter();
      final controller = CoachApplicationController(
        SubmitCoachApplication(CoachApplicationRepositoryImpl(_SilentSource())),
        presenter: presenter,
      );
      controller.openRegistration();

      final ok = await controller.submit(
          _complete.copyWith(dateOfBirth: DateTime(1996, 4, 18)));

      expect(ok, isTrue);
      expect(presenter.asks, 1);
    });

    test('does not follow a submission that never saved', () async {
      final presenter = _RecordingPresenter();
      final controller = CoachApplicationController(
        SubmitCoachApplication(CoachApplicationRepositoryImpl(_SilentSource())),
        presenter: presenter,
      );
      controller.openRegistration();

      final ok = await controller.submit(const CoachApplication(fullName: 'Ahmed'));

      expect(ok, isFalse);
      expect(presenter.asks, 0);
    });

    test('is never asked in a build with no backend', () async {
      final presenter = _RecordingPresenter();
      final controller = CoachApplicationController(null, presenter: presenter);
      controller.openRegistration();

      await controller.submit(_complete.copyWith(dateOfBirth: DateTime(1996, 4, 18)));

      expect(presenter.asks, 0);
    });
  });

  group('the real presenter', () {
    test('a platform with no notification surface answers no and never throws',
        () async {
      final presenter =
          NotificationPresenterImpl(LocalNotificationGateway());

      expect(await presenter.ensurePermission(), isFalse);
      expect(
        await presenter.present(id: 'n-1', title: 'Approved', body: null),
        isFalse,
      );
    });

    test('each row maps to its own non-negative id', () {
      final a = NotificationPresenterImpl.notificationId('n-1');
      final b = NotificationPresenterImpl.notificationId('n-2');

      expect(a, isNot(b));
      expect(a, greaterThanOrEqualTo(0));
      expect(b, greaterThanOrEqualTo(0));
      // Stable for the same row, so reopening cannot stack the same line.
      expect(NotificationPresenterImpl.notificationId('n-1'), a);
    });
  });
}
