import 'package:shared_preferences/shared_preferences.dart';

/// Réglages de confort gardés sur le téléphone (jamais de donnée sensible : ni PIN, ni solde).
class AppPreferences {
  AppPreferences(this._preferences);

  static const String _balanceHiddenKey = 'balance_hidden';
  static const String _notificationsKey = 'notifications_enabled';

  final SharedPreferences _preferences;

  /// Le solde est masqué par défaut (« •••••• »), l'œil l'affiche.
  bool get balanceHidden => _preferences.getBool(_balanceHiddenKey) ?? true;

  Future<void> setBalanceHidden(bool value) =>
      _preferences.setBool(_balanceHiddenKey, value);

  /// Les notifications push sont activées par défaut ; le réglage les coupe pour ce téléphone.
  bool get notificationsEnabled =>
      _preferences.getBool(_notificationsKey) ?? true;

  Future<void> setNotificationsEnabled(bool value) =>
      _preferences.setBool(_notificationsKey, value);
}
