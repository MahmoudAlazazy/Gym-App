/// What a notification is about. The database stores the kind, and the app
/// writes the words, because the title and body columns are English fallbacks
/// for a client reading the app in Arabic.
enum NotificationKind {
  /// Something the admin wrote, not a decision on anything he asked for. The
  /// row carries the text as one block: there is no separate title, and the
  /// heading above it is the app's own line.
  announcement,
  applicationApproved,
  applicationRejected,
  subscriptionApproved,
  subscriptionRejected,
  unknown;

  static NotificationKind parse(String? value) => switch (value) {
        'announcement' => NotificationKind.announcement,
        'application_approved' => NotificationKind.applicationApproved,
        'application_rejected' => NotificationKind.applicationRejected,
        'subscription_approved' => NotificationKind.subscriptionApproved,
        'subscription_rejected' => NotificationKind.subscriptionRejected,
        _ => NotificationKind.unknown,
      };

  bool get isDecision =>
      this == applicationApproved ||
      this == applicationRejected ||
      this == subscriptionApproved ||
      this == subscriptionRejected;
}

/// One row of public.notifications.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.createdAt,
    this.body,
    this.applicationId,
    this.subscriptionId,
    this.readAt,
  });

  final String id;
  final NotificationKind kind;

  /// The English fallback the row carries. The app prefers its own words for
  /// the kind and uses this only when the kind is one it does not know.
  final String title;
  final String? body;
  final String? applicationId;
  final String? subscriptionId;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get isUnread => readAt == null;

  AppNotification copyWith({DateTime? readAt}) => AppNotification(
        id: id,
        kind: kind,
        title: title,
        body: body,
        applicationId: applicationId,
        subscriptionId: subscriptionId,
        readAt: readAt ?? this.readAt,
        createdAt: createdAt,
      );
}
