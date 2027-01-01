import 'package:dartz/dartz.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/notifications/models/app_notification.dart';
import 'package:two_w/features/notifications/repositories/notifications_repository.dart';

/// Notifications de test : on règle la liste, il garde les « marquer lu ».
class FakeNotificationsRepository implements NotificationsRepository {
  List<AppNotification> items = [];
  NetworkError? loadFailure;
  NetworkError? markFailure;
  final List<List<String>> marked = [];

  @override
  Future<Either<NetworkError, List<AppNotification>>> load() async {
    final error = loadFailure;
    if (error != null) return Left(error);
    return Right(List.of(items));
  }

  @override
  Future<Either<NetworkError, Unit>> markRead(List<String> ids) async {
    final error = markFailure;
    if (error != null) return Left(error);
    marked.add(ids);
    return const Right(unit);
  }
}
