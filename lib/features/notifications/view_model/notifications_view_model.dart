import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/utils/date_format.dart';
import '../models/app_notification.dart';
import '../repositories/notifications_repository.dart';

class NotificationGroup {
  const NotificationGroup(this.title, this.items);

  final String title;
  final List<AppNotification> items;
}

/// Écran 26 : les alertes de l'utilisateur, par jour. Les non lues sont mises en avant.
class NotificationsViewModel extends BaseViewModel {
  NotificationsViewModel({required this.repository, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final NotificationsRepository repository;
  final DateTime Function() _clock;

  List<AppNotification> _items = const [];
  bool _loaded = false;
  bool _failed = false;

  DateTime get now => _clock();
  bool get hasLoaded => _loaded;
  bool get hasFailed => _failed && _items.isEmpty;
  bool get isEmpty => _loaded && !hasFailed && _items.isEmpty;
  int get unreadCount => _items.where((n) => !n.read).length;

  List<NotificationGroup> get groups {
    final result = <NotificationGroup>[];
    var current = <AppNotification>[];
    DateTime? day;
    for (final item in _items) {
      if (day != null && !isSameDay(day, item.createdAt)) {
        result.add(NotificationGroup(formatDayHeader(day, now: now), current));
        current = <AppNotification>[];
      }
      day = item.createdAt;
      current.add(item);
    }
    if (day != null) {
      result.add(NotificationGroup(formatDayHeader(day, now: now), current));
    }
    return result;
  }

  Future<void> load() async {
    final result = await repository.load();
    result.fold((_) => _failed = true, (items) {
      _failed = false;
      _items = items;
    });
    _loaded = true;
    notifyListeners();
  }

  /// Marque une notification comme lue (au toucher). Sans effet si elle l'est déjà.
  Future<void> open(AppNotification notification) async {
    if (notification.read) return;
    await _markRead([notification.id]);
  }

  /// Le bouton « tout lu » (✓✓).
  Future<void> markAllRead() async {
    final ids = [
      for (final n in _items)
        if (!n.read) n.id,
    ];
    if (ids.isEmpty) return;
    await _markRead(ids);
  }

  Future<void> _markRead(List<String> ids) async {
    final result = await repository.markRead(ids);
    // Si l'écriture échoue (pas de réseau), on ne prétend pas que c'est lu.
    if (result.isLeft()) return;
    _items = [for (final n in _items) ids.contains(n.id) ? n.asRead() : n];
    notifyListeners();
  }
}
