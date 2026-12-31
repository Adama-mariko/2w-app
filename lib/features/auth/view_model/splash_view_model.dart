import '../repositories/auth_repository.dart';

enum SplashDestination { register, login, home, blocked }

/// Décide où envoyer l'utilisateur au démarrage.
class SplashViewModel {
  SplashViewModel({required this.repository});

  final AuthRepository repository;

  Future<SplashDestination> resolve() async {
    if (!repository.isSignedIn) {
      return repository.hasAccountOnDevice
          ? SplashDestination.login
          : SplashDestination.register;
    }

    final profile = await repository.loadProfile();
    return profile.fold(
      // Session ouverte mais ni réseau ni cache : on repasse par la connexion.
      (_) => SplashDestination.login,
      (value) {
        if (value.blocked) return SplashDestination.blocked;
        // Un PIN temporaire n'a pas été changé : il faut se reconnecter pour le faire.
        if (value.mustChangePin) return SplashDestination.login;
        return SplashDestination.home;
      },
    );
  }
}
