import '../../../core/common/view_models/base_view_model.dart';
import '../../auth/repositories/auth_repository.dart';

/// Écran 12 : le montant, avec des montants rapides et le solde disponible.
class AmountViewModel extends BaseViewModel {
  AmountViewModel({required this.auth});

  final AuthRepository auth;

  /// Montants rapides de la maquette.
  static const List<int> quickAmounts = [1000, 2000, 5000, 10000];

  /// 9 chiffres au plus : l'API refuse au-delà d'un milliard, et les plafonds sont contrôlés
  /// côté serveur.
  static const int maxDigits = 9;

  String _digits = '';
  int? _balance;

  int get amount => _digits.isEmpty ? 0 : int.parse(_digits);

  /// Solde connu, pour l'affichage seulement. `null` tant qu'il n'est pas chargé.
  int? get balance => _balance;

  bool get canContinue => amount > 0;

  Future<void> loadBalance() async {
    final result = await auth.loadProfile();
    result.fold((_) {}, (profile) => _balance = profile.balance);
    notifyListeners();
  }

  void addDigit(String digit) {
    if (_digits.isEmpty && digit == '0') return;
    _append(digit);
  }

  /// La touche « 000 » : ne fait rien tant qu'aucun chiffre n'est saisi.
  void addThousands() {
    if (_digits.isEmpty) return;
    _append('000');
  }

  void _append(String value) {
    if (_digits.length + value.length > maxDigits) return;
    _digits += value;
    notifyListeners();
  }

  void delete() {
    if (_digits.isEmpty) return;
    _digits = _digits.substring(0, _digits.length - 1);
    notifyListeners();
  }

  void setQuick(int value) {
    _digits = value.toString();
    notifyListeners();
  }
}
