import 'package:shared_preferences/shared_preferences.dart';

/// Réglages de confort gardés sur le téléphone (jamais de donnée sensible : ni PIN, ni solde).
class AppPreferences {
  AppPreferences(this._preferences);

  static const String _balanceHiddenKey = 'balance_hidden';

  final SharedPreferences _preferences;

  /// Le solde est masqué par défaut (« •••••• »), l'œil l'affiche.
  bool get balanceHidden => _preferences.getBool(_balanceHiddenKey) ?? true;

  Future<void> setBalanceHidden(bool value) =>
      _preferences.setBool(_balanceHiddenKey, value);
}
