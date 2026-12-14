import 'package:flutter/foundation.dart';

import '../../domain/repositories/notification_presenter.dart';
import '../datasources/local_notification_gateway.dart';

/// The real presenter: the plugin, with every platform failure turned into a
/// quiet no.
///
/// A phone that refuses, a build where the plugin is not registered, and a
/// missing channel all end the same way for the caller: the app keeps working
/// and the row stays in the list with its badge. Nothing here can fail the
/// action that asked.
class NotificationPresenterImpl implements NotificationPresenter {
  const NotificationPresenterImpl(this._gateway);

  final LocalNotificationGateway _gateway;

  @override
  Future<bool> ensurePermission() async {
    try {
      return await _gateway.requestPermission();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> present({
    required String id,
    required String title,
    String? body,
  }) async {
    try {
      await _gateway.show(id: notificationId(id), title: title, body: body);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// A stable int for the shade, from the row's own id.
  ///
  /// Two rows that hash to the same int would replace each other on the shade,
  /// which is a lost line rather than a wrong one, so the cheap mapping is
  /// enough here.
  @visibleForTesting
  static int notificationId(String id) => id.hashCode & 0x7fffffff;
}
