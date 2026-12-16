import 'dart:async';

import '../../../core/state/controller.dart';
import '../domain/entities/app_notification.dart';
import '../domain/repositories/notifications_repository.dart';

/// The bell, the badge and the list.
///
/// One controller for both, so the count and the list can never disagree: the
/// count is computed from the same rows the list shows, and marking one read
/// moves both at once. A live update from the database replaces the list, so a
/// decision that lands while he is looking arrives without a pull to refresh.
class NotificationsController extends Controller {
  NotificationsController({this.repository});

  final NotificationsRepository? repository;

  List<AppNotification> _items = const [];
  final List<AppNotification> _arrivals = [];
  StreamSubscription<List<AppNotification>>? _subscription;
  Object? _streamError;

  /// The first snapshot from the feed is the list he already has, not news.
  bool _sawFirstSnapshot = false;

  /// The last error the live feed reported, if any. Null when it is healthy.
  Object? get streamError => _streamError;

  List<AppNotification> get items => _items;

  /// The server's own unread count, once it has been asked.
  int? _serverUnread;

  /// The badge: the server's number when it has one, so unread rows past the
  /// first page still count, and the rows in hand otherwise.
  int get unreadCount =>
      _serverUnread ?? _items.where((n) => n.isUnread).length;

  bool get isDemo => repository == null;

  bool get hasUnread => unreadCount > 0;

  Future<void> load() async {
    final repo = repository;
    if (repo == null) return;
    await run(() async {
      _items = await repo.list();
      _serverUnread = await repo.unreadCount();
    });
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
          final known = {for (final n in _items) n.id};
          _arrivals.addAll([
            for (final n in rows)
              if (!known.contains(n.id) && n.isUnread) n,
          ]);
        }
        _sawFirstSnapshot = true;
        _items = rows;
        notifyListeners();
        // The list is a page; the badge is the whole account.
        unawaited(repo.unreadCount().then((value) {
          if (value == null) return;
          _serverUnread = value;
          notifyListeners();
        }));
      },
      // A dropped socket is not a failed read: the list he already has stays,
      // and the next load or reopen catches up. The error is kept for the
      // screen to show if it wants to.
      onError: (Object e) {
        _streamError = e;
        notifyListeners();
      },
    );
  }

  Future<void> markRead(String id) async {
    final repo = repository;
    if (repo == null) return;
    final index = _items.indexWhere((n) => n.id == id);
    if (index == -1 || !_items[index].isUnread) return;
    final before = _items;
    // Shown as read immediately, because the update is the server's to confirm
    // and a badge that lags a tap reads as a broken button. A failure puts it
    // back rather than leaving a lie on screen.
    _items = [
      for (final n in _items)
        n.id == id ? n.copyWith(readAt: DateTime.now()) : n,
    ];
    notifyListeners();
    final ok = await run(() => repo.markRead(id));
    if (!ok) {
      _items = before;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
