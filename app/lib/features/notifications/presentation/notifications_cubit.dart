import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/app_notification.dart';
import '../domain/repositories/notifications_repository.dart';

/// The bell, the badge and the list, as one immutable value.
class NotificationsState {
  const NotificationsState({
    this.items = const [],
    this.serverUnread,
    this.streamError,
    this.busy = false,
    this.failure,
  });

  const NotificationsState.initial() : this();

  final List<AppNotification> items;

  /// The server's own unread count, once it has been asked.
  final int? serverUnread;

  /// The last error the live feed reported, if any. Null when it is healthy.
  final Object? streamError;

  final bool busy;
  final Object? failure;

  /// The badge: the server's number when it has one, so unread rows past the
  /// first page still count, and the rows in hand otherwise.
  int get unreadCount => serverUnread ?? items.where((n) => n.isUnread).length;

  bool get hasUnread => unreadCount > 0;
}

/// One cubit for both the count and the list, so they can never disagree: the
/// count is computed from the same rows the list shows, and marking one read
/// moves both at once. A live update from the database replaces the list, so a
/// decision that lands while he is looking arrives without a pull to refresh.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit({this.repository}) : super(const NotificationsState.initial());

  final NotificationsRepository? repository;

  final List<AppNotification> _arrivals = [];
  StreamSubscription<List<AppNotification>>? _subscription;

  /// The first snapshot from the feed is the list he already has, not news.
  bool _sawFirstSnapshot = false;

  bool get isDemo => repository == null;
  bool get busy => state.busy;
  Object? get failure => state.failure;
  List<AppNotification> get items => state.items;
  int get unreadCount => state.unreadCount;
  bool get hasUnread => state.hasUnread;
  Object? get streamError => state.streamError;

  Future<void> load() async {
    final repo = repository;
    if (repo == null) return;
    emit(NotificationsState(
        items: state.items,
        serverUnread: state.serverUnread,
        streamError: state.streamError,
        busy: true));
    try {
      final rows = await repo.list();
      final unread = await repo.unreadCount();
      emit(NotificationsState(items: rows, serverUnread: unread));
    } catch (e) {
      emit(NotificationsState(
          items: state.items,
          serverUnread: state.serverUnread,
          streamError: state.streamError,
          failure: e));
    }
  }

  /// Rows that landed after the list was already showing and that he has not
  /// seen. Taken rather than read, so each row is announced once and no rebuild
  /// puts the same line on the shade again.
  List<AppNotification> takeArrivals() {
    if (_arrivals.isEmpty) return const [];
    final taken = List<AppNotification>.unmodifiable(_arrivals);
    _arrivals.clear();
    return taken;
  }

  /// Follows the table while the app is open. Safe to call twice.
  void watch() {
    final repo = repository;
    if (repo == null || _subscription != null) return;
    _subscription = repo.watch().listen(
      (rows) {
        // Announcing the first snapshot would fire a notification for every
        // unread row the moment he opens the app, which is the one time he can
        // see the list himself.
        if (_sawFirstSnapshot) {
          final known = {for (final n in state.items) n.id};
          _arrivals.addAll([
            for (final n in rows)
              if (!known.contains(n.id) && n.isUnread) n,
          ]);
        }
        _sawFirstSnapshot = true;
        emit(NotificationsState(
            items: rows,
            serverUnread: state.serverUnread,
            streamError: state.streamError));
        // The list is a page; the badge is the whole account.
        unawaited(repo.unreadCount().then((value) {
          if (value == null) return;
          emit(NotificationsState(
              items: state.items,
              serverUnread: value,
              streamError: state.streamError));
        }));
      },
      // A dropped socket is not a failed read: the list he already has stays,
      // and the next load or reopen catches up. The error is kept for the
      // screen to show if it wants to.
      onError: (Object e) {
        emit(NotificationsState(
            items: state.items,
            serverUnread: state.serverUnread,
            streamError: e));
      },
    );
  }

  Future<void> markRead(String id) async {
    final repo = repository;
    if (repo == null) return;
    final index = state.items.indexWhere((n) => n.id == id);
    if (index == -1 || !state.items[index].isUnread) return;
    final before = state.items;
    // Shown as read immediately, because the update is the server's to confirm
    // and a badge that lags a tap reads as a broken button. A failure puts it
    // back rather than leaving a lie on screen.
    emit(NotificationsState(
      items: [
        for (final n in state.items)
          n.id == id ? n.copyWith(readAt: DateTime.now()) : n,
      ],
      serverUnread: state.serverUnread,
      streamError: state.streamError,
    ));
    try {
      await repo.markRead(id);
    } catch (e) {
      emit(NotificationsState(
          items: before,
          serverUnread: state.serverUnread,
          streamError: state.streamError,
          failure: e));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
