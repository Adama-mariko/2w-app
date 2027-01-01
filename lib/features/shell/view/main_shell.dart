import 'package:flutter/material.dart';

import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../auth/repositories/auth_repository.dart';
import '../../history/view/history_view.dart';
import '../../home/view/home_view.dart';
import '../../merchant/view/merchant_qr_view.dart';
import 'coming_soon_view.dart';

/// Le cadre de l'app : les 4 onglets du bas (Accueil, Historique, Mon QR, Paramètres).
class MainShell extends StatefulWidget {
  const MainShell({this.initialIndex = 0, super.key});

  /// L'onglet affiché à l'ouverture (0 = Accueil, 1 = Historique…).
  final int initialIndex;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index = widget.initialIndex;

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeView(onSeeAllTransactions: () => _select(1)),
          HistoryView(active: _index == 1),
          MerchantQrView(showBack: false, active: _index == 2),
          const _TemporarySettings(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz_rounded),
            label: 'Historique',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_2_rounded),
            label: 'Mon QR',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Paramètres',
          ),
        ],
      ),
    );
  }
}

/// Provisoire : l'écran Paramètres complet arrive avec `feat/settings`. En attendant, il permet
/// de se déconnecter (nécessaire pour tester les comptes).
class _TemporarySettings extends StatelessWidget {
  const _TemporarySettings();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Expanded(child: ComingSoonBody(title: 'Paramètres')),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: OutlinedButton(
              key: const ValueKey('logout'),
              onPressed: () async {
                await sl<AuthRepository>().signOut();
                offAll(Routes.login);
              },
              child: const Text('Se déconnecter'),
            ),
          ),
        ),
      ],
    );
  }
}
