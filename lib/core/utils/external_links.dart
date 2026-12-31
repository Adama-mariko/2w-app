import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';

/// Adresse WhatsApp avec un message déjà écrit. Pure : facile à tester.
Uri whatsAppUri(String message, {String number = AppConfig.supportWhatsApp}) =>
    Uri.https('wa.me', '/$number', {'text': message});

/// Ouvre WhatsApp (ou le navigateur à défaut). Renvoie faux si rien ne peut l'ouvrir.
Future<bool> openWhatsApp(String message) async {
  try {
    return await launchUrl(
      whatsAppUri(message),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}
