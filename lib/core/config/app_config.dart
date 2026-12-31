/// Réglages de l'app qui ne dépendent pas de l'environnement.
class AppConfig {
  AppConfig._();

  /// Numéro WhatsApp de World-Wallet (sans « + »), utilisé pour « PIN oublié » et
  /// « Contacter World-Wallet ». À REMPLACER par le vrai numéro avant la livraison.
  static const String supportWhatsApp = '22800000000';

  static const String countryPrefix = '+228';
  static const int phoneLength = 8;
  static const int pinLength = 4;
}
