import 'package:flutter/material.dart';

import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../auth/repositories/auth_repository.dart';
import '../../auth/view_model/splash_view_model.dart';

/// Écran 1 : le logo 2W centré sur fond blanc, comme l'écran natif, puis l'écran qui convient (inscription,
/// connexion ou accueil selon la session du téléphone).
class SplashView extends StatefulWidget {
  /// Sans [viewModel], l'écran reste fixe (utile pour les tests d'affichage).
  const SplashView({this.viewModel, super.key});

  final SplashViewModel? viewModel;

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  static const Duration _minimumDisplay = Duration(milliseconds: 600);

  @override
  void initState() {
    super.initState();
    final viewModel = widget.viewModel;
    if (viewModel != null) _route(viewModel);
  }

  Future<void> _route(SplashViewModel viewModel) async {
    final results = await Future.wait<Object?>([
      viewModel.resolve(),
      Future<void>.delayed(_minimumDisplay),
    ]);
    if (!mounted) return;

    switch (results.first! as SplashDestination) {
      case SplashDestination.register:
        offAll(Routes.register);
      case SplashDestination.login:
        offAll(Routes.login);
      case SplashDestination.home:
        offAll(Routes.home);
      case SplashDestination.blocked:
        await sl<AuthRepository>().signOut();
        offAll(Routes.accountBlocked);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Même fond blanc et même logo que l'écran natif d'Android : pas de saut à l'ouverture.
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(child: BrandLogo(size: 132)),
    );
  }
}
