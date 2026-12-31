import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/repositories/auth_repository.dart';
import '../view_model/home_view_model.dart';

/// Accueil provisoire, remplacé par l'accueil de la maquette dans `feat/home`.
class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late final HomeViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = HomeViewModel(repository: sl<AuthRepository>())..load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<HomeViewModel>(
        builder: (context, vm, _) {
          final profile = vm.profile;
          return Scaffold(
            appBar: AppBar(title: const Text('2W')),
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: vm.isLoading && profile == null
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bonjour ${profile?.name ?? ''}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Votre ID : ${profile?.userCode ?? ''}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Solde : ${profile?.balance ?? 0} FCFA',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        OutlinedButton(
                          key: const ValueKey('logout'),
                          onPressed: () async {
                            await vm.signOut();
                            offAll(Routes.login);
                          },
                          child: const Text('Se déconnecter'),
                        ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}
