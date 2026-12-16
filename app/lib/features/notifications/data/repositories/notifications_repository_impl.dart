import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/notifications_gateway.dart';

/// The notifications repository. The codes matter to the screen: [missingTable]
/// means the notifications table is not on this project yet, which is a
/// different thing from an empty list.
class NotificationsRepositoryImpl implements NotificationsRepository {
  const NotificationsRepositoryImpl(this._gateway);

  final NotificationsGateway _gateway;

  static const String missingTable = 'notifications_table_missing';
  static const String notSignedIn = 'not_signed_in';

  @override
  Future<List<AppNotification>> list() async {
    try {
      final rows = await _gateway.selectRows();
      return [for (final row in rows) notificationFromRow(row)];
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: _code(e));
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Stream<List<AppNotification>> watch() => _gateway
      .watchRows()
      .map((rows) => [for (final row in rows) notificationFromRow(row)]);

  @override
  Future<int?> unreadCount() async {
    try {
      return await _gateway.unreadCount();
    } catch (_) {
      // A count is a badge, not a fact the screen depends on: no answer leaves
      // the badge counting the rows it has.
      return null;
    }
  }

  @override
  Future<void> markRead(String id) async {
    try {
      await _gateway.updateReadAt(id, DateTime.now());
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: _code(e));
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Future<void> saveDeviceToken({
    required String userId,
    required String token,
    required String platform,
  }) async {
    try {
      await _gateway.upsertDeviceToken(
          userId: userId, token: token, platform: platform);
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: _code(e));
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Future<void> forgetDeviceToken(String token) async {
    try {
      await _gateway.deleteDeviceToken(token);
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: _code(e));
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  /// A missing table is the one failure with an action behind it: run the
  /// notifications SQL on the project.
  static String _code(PostgrestException e) {
    if (e.code == '42P01' || e.message.contains('does not exist')) {
      return missingTable;
    }
    return e.code ?? 'backend';
  }
}
