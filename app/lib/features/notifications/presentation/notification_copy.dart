import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../domain/entities/app_notification.dart';

/// The words for a notification, in the reader's language.
///
/// The row carries English title and body as a fallback for a client whose kind
/// this build does not know yet. For the four kinds it does know, the app writes
/// its own line, so an Arabic reader never gets an English decision.
class NotificationCopy {
  const NotificationCopy({required this.title, this.body});

  final String title;
  final String? body;

  static NotificationCopy of(AppLocalizations l, AppNotification n) =>
      switch (n.kind) {
        // The admin's text is the message, so it is shown exactly as written
        // under the app's own heading. Nothing here rewrites his words.
        NotificationKind.announcement => NotificationCopy(
            title: l.notifAnnouncementTitle,
            body: n.body ?? n.title,
          ),
        NotificationKind.applicationApproved => NotificationCopy(
            title: l.notifApplicationApprovedTitle,
            body: l.notifApplicationApprovedBody,
          ),
        NotificationKind.applicationRejected => NotificationCopy(
            title: l.notifApplicationRejectedTitle,
            // The reviewer's note is the only part of a refusal that is his,
            // so it is shown as written, under the app's own heading.
            body: n.body ?? l.notifApplicationRejectedBody,
          ),
        NotificationKind.subscriptionApproved => NotificationCopy(
            title: l.notifSubscriptionApprovedTitle,
            body: l.notifSubscriptionApprovedBody,
          ),
        NotificationKind.subscriptionRejected => NotificationCopy(
            title: l.notifSubscriptionRejectedTitle,
            body: n.body ?? l.notifSubscriptionRejectedBody,
          ),
        NotificationKind.unknown =>
          NotificationCopy(title: n.title, body: n.body),
      };
}
