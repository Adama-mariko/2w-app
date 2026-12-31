import 'package:get/get.dart';

import '../../features/splash/view/splash_view.dart';

/// Noms des écrans. Chaque fonctionnalité ajoute les siens ici.
class Routes {
  Routes._();

  static const String splash = '/';
}

final List<GetPage<dynamic>> appPages = [
  GetPage(name: Routes.splash, page: () => const SplashView()),
];
