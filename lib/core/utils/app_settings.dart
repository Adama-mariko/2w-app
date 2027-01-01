import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';

import '../config/app_config.dart';

/// Ouvre la page de 2W dans les réglages Android (pour autoriser la caméra).
/// Renvoie faux si le téléphone ne peut pas l'ouvrir.
Future<bool> openAppSettings() async {
  try {
    await const AndroidIntent(
      action: 'android.settings.APPLICATION_DETAILS_SETTINGS',
      data: 'package:${AppConfig.packageName}',
      flags: <int>[Flag.FLAG_ACTIVITY_NEW_TASK],
    ).launch();
    return true;
  } catch (_) {
    return false;
  }
}
