import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/utils/phone_utils.dart';

/// Écran « Créer mon compte » : vérifie le nom et le numéro avant le choix du PIN.
class RegisterViewModel extends BaseViewModel {
  String _name = '';
  String _phone = '';

  String get name => _name;
  String get phone => _phone;

  void setName(String value) {
    _name = value;
    notifyListeners();
  }

  void setPhone(String value) {
    _phone = digitsOnly(value);
    notifyListeners();
  }

  /// Le serveur garde le dernier mot ; ici on évite seulement un aller-retour inutile.
  bool get canContinue => _name.trim().length >= 2 && isValidLocalPhone(_phone);
}
