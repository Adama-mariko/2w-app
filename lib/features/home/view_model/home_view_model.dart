import '../../../core/common/view_models/base_view_model.dart';
import '../../auth/models/user_profile.dart';
import '../../auth/repositories/auth_repository.dart';

/// Provisoire : l'accueil complet (3 états, solde, dernières opérations) arrive avec `feat/home`.
class HomeViewModel extends BaseViewModel {
  HomeViewModel({required this.repository});

  final AuthRepository repository;

  UserProfile? _profile;
  UserProfile? get profile => _profile;

  Future<void> load() async {
    setLoading(true);
    final result = await repository.loadProfile();
    _profile = result.fold((_) => null, (value) => value);
    setLoading(false);
  }

  Future<void> signOut() => repository.signOut();
}
