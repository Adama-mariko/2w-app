import 'package:firebase_messaging/firebase_messaging.dart';

import '../../../core/logger/app_logger.dart';
import '../../../core/network/functions_client.dart';

/// Les notifications push (FCM) : demande l'autorisation et enregistre le téléphone auprès de
/// l'API pour recevoir « Cash reçu » même application fermée.
abstract class PushService {
  /// À appeler une fois connecté. Ne lève jamais d'erreur : sans push, l'app marche quand même.
  Future<void> register();

  /// Retire ce téléphone de l'API (réglage coupé ou déconnexion). Ne lève jamais d'erreur.
  Future<void> unregister();
}

class FirebasePushService implements PushService {
  FirebasePushService({required this.functions, this._messaging});

  final FunctionsClient functions;
  final FirebaseMessaging? _messaging;

  bool _registered = false;

  FirebaseMessaging get _fcm => _messaging ?? FirebaseMessaging.instance;

  @override
  Future<void> register() async {
    if (_registered) return;
    try {
      final settings = await _fcm.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        AppLogger.i('Notifications push refusées par l\'utilisateur');
        return;
      }
      // `getToken` est marqué obsolète : son remplaçant (`register`) donne un identifiant
      // d'installation, pas le jeton FCM que `registerDevice` (2w-api) envoie à Firebase.
      // ignore: deprecated_member_use
      final token = await _fcm.getToken();
      if (token == null) return;
      final result = await functions.call('registerDevice', {'token': token});
      result.fold(
        (error) => AppLogger.w('Téléphone non enregistré : ${error.id}'),
        (_) => _registered = true,
      );
      // Le jeton peut changer : on le renvoie à l'API.
      // ignore: deprecated_member_use
      _fcm.onTokenRefresh.listen((fresh) async {
        await functions.call('registerDevice', {'token': fresh});
      });
    } catch (error) {
      // Projet Firebase fictif (émulateurs) ou Google Play Services absent : pas de push.
      AppLogger.w('Push indisponible : $error');
    }
  }

  @override
  Future<void> unregister() async {
    try {
      // ignore: deprecated_member_use
      final token = await _fcm.getToken();
      if (token != null) {
        await functions.call('unregisterDevice', {'token': token});
      }
    } catch (error) {
      AppLogger.w('Désinscription push impossible : $error');
    }
    _registered = false;
  }
}
