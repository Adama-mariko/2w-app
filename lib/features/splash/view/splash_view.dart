import 'package:flutter/material.dart';

import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../auth/repositories/auth_repository.dart';
import '../../auth/view_model/splash_view_model.dart';

/// Écran 1 : le logo 2W sur fond sombre, puis l'écran qui convient (inscription,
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
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0B),
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.2),
            radius: 0.9,
            colors: [Color(0x66FF6B00), Color(0x00FF6B00)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 5),
              const BrandLogo(size: 104, bordered: true),
              const SizedBox(height: 24),
              const Text(
                '2W',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 44,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Payez et encaissez par QR code',
                style: TextStyle(color: Color(0xFFBBBBBB), fontSize: 16),
              ),
              const SizedBox(height: 32),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: const SizedBox(
                  width: 120,
                  height: 4,
                  child: LinearProgressIndicator(
                    backgroundColor: Color(0xFF2A2A2A),
                    color: AppColors.primary,
                  ),
                ),
              ),
              const Spacer(flex: 6),
              const Text(
                'by World-Wallet · Lomé',
                style: TextStyle(color: Color(0xFF888888), fontSize: 13),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
