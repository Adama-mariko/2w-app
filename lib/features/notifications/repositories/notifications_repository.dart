import 'package:dartz/dartz.dart';

import '../../../core/network/network_error.dart';
import '../models/app_notification.dart';

abstract class NotificationsRepository {
  /// Les dernières notifications, de la plus récente à la plus ancienne. Sans réseau : la
  /// dernière liste connue.
  Future<Either<NetworkError, List<AppNotification>>> load();

  /// Marque des notifications comme lues (seul champ que les règles Firestore laissent changer).
  Future<Either<NetworkError, Unit>> markRead(List<String> ids);
}
