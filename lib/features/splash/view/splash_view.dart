import 'package:flutter/material.dart';

import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/repositories/auth_repository.dart';
import '../../auth/view_model/splash_view_model.dart';

/// Écran 1 : le logo 2W sur fond orange, puis l'écran qui convient (inscription,
/// connexion ou accueil selon la session du téléphone).
class SplashView extends StatefulWidget {
  /// Sans [viewModel], l'écran reste fixe (utile pour les tests d'affichage).
  const SplashView({this.viewModel, super.key});

  final SplashViewModel? viewModel;

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  static const Duration _minimumDisplay = Duration(milliseconds: 1200);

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
    return const Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '2W',
              style: TextStyle(
                color: Colors.white,
                fontSize: 64,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Payez et encaissez par QR code',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            SizedBox(height: 40),
            Text(
              'by World-Wallet · Lomé',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
