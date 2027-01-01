import 'package:get/get.dart';

import '../../features/auth/repositories/auth_repository.dart';
import '../../features/auth/view/account_blocked_view.dart';
import '../../features/auth/view/account_locked_view.dart';
import '../../features/auth/view/create_pin_view.dart';
import '../../features/auth/view/forgot_pin_view.dart';
import '../../features/auth/view/login_view.dart';
import '../../features/auth/view/new_pin_view.dart';
import '../../features/auth/view/pin_incorrect_view.dart';
import '../../features/auth/view/register_view.dart';
import '../../features/auth/view_model/splash_view_model.dart';
import '../../features/home/models/merchant_info.dart';
import '../../features/merchant/view/become_merchant_view.dart';
import '../../features/merchant/view/merchant_status_view.dart';
import '../../features/shell/view/coming_soon_view.dart';
import '../../features/shell/view/main_shell.dart';
import '../../features/splash/view/splash_view.dart';
import '../network/network_injection_container.dart';

/// Noms des écrans. Chaque fonctionnalité ajoute les siens ici.
class Routes {
  Routes._();

  static const String splash = '/';
  static const String register = '/register';
  static const String createPin = '/create-pin';
  static const String login = '/login';
  static const String forgotPin = '/forgot-pin';
  static const String newPin = '/new-pin';
  static const String pinIncorrect = '/pin-incorrect';
  static const String accountLocked = '/account-locked';
  static const String accountBlocked = '/account-blocked';
  static const String home = '/home';
  static const String comingSoon = '/coming-soon';
  static const String becomeMerchant = '/become-merchant';
  static const String merchantStatus = '/merchant-status';
}

String? _text(Object? value) => value is String ? value : null;

final List<GetPage<dynamic>> appPages = [
  GetPage(
    name: Routes.splash,
    page: () => SplashView(
      viewModel: SplashViewModel(repository: sl<AuthRepository>()),
    ),
  ),
  GetPage(
    name: Routes.register,
    page: () => RegisterView(message: _text(Get.arguments)),
  ),
  GetPage(
    name: Routes.createPin,
    page: () {
      final args = Get.arguments as Map<String, dynamic>;
      return CreatePinView(
        name: args['name'] as String,
        phone: args['phone'] as String,
      );
    },
  ),
  GetPage(
    name: Routes.login,
    page: () => LoginView(message: _text(Get.arguments)),
  ),
  GetPage(name: Routes.forgotPin, page: () => const ForgotPinView()),
  GetPage(
    name: Routes.newPin,
    page: () => NewPinView(currentPin: Get.arguments as String),
  ),
  GetPage(
    name: Routes.pinIncorrect,
    page: () => PinIncorrectView(attemptsLeft: (Get.arguments as int?) ?? 0),
  ),
  GetPage(
    name: Routes.accountLocked,
    page: () => AccountLockedView(lockedUntilMs: Get.arguments as int?),
  ),
  GetPage(name: Routes.accountBlocked, page: () => const AccountBlockedView()),
  GetPage(name: Routes.home, page: () => const MainShell()),
  GetPage(name: Routes.becomeMerchant, page: () => const BecomeMerchantView()),
  GetPage(
    name: Routes.merchantStatus,
    page: () => MerchantStatusView(info: Get.arguments as MerchantInfo),
  ),
  GetPage(
    name: Routes.comingSoon,
    page: () => ComingSoonView(title: _text(Get.arguments) ?? ''),
  ),
];
