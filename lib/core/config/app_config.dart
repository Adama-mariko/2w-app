/// Réglages de l'app qui ne dépendent pas de l'environnement.
class AppConfig {
  AppConfig._();

  /// Numéro WhatsApp de World-Wallet (Charles), sans « + » : utilisé par « PIN oublié »
  /// et « Contacter World-Wallet ».
  static const String supportWhatsApp = '22898155714';

  /// Identifiant Android de l'app.
  static const String packageName = 'com.worldwallet.two_w';

  static const String countryPrefix = '+228';
  static const int phoneLength = 8;
  static const int pinLength = 4;
}
