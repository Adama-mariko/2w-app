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
import '../../features/budget/view/budget_view.dart';
import '../../features/history/view/transaction_detail_view.dart';
import '../../features/home/models/merchant_info.dart';
import '../../features/home/models/transaction_item.dart';
import '../../features/merchant/view/become_merchant_view.dart';
import '../../features/merchant/view/merchant_qr_view.dart';
import '../../features/merchant/view/merchant_status_view.dart';
import '../../features/notifications/view/notifications_view.dart';
import '../../features/pay/models/payment_draft.dart';
import '../../features/pay/models/payment_receipt.dart';
import '../../features/pay/view/amount_view.dart';
import '../../features/pay/view/confirm_view.dart';
import '../../features/pay/view/enter_merchant_id_view.dart';
import '../../features/pay/view/pay_error_views.dart';
import '../../features/pay/view/payment_success_view.dart';
import '../../features/pay/view/scan_view.dart';
import '../../features/profile/view/profile_view.dart';
import '../../features/settings/view/change_pin_view.dart';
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
  static const String merchantQr = '/merchant-qr';
  static const String budget = '/budget';
  static const String profile = '/profile';
  static const String changePin = '/change-pin';
  static const String notifications = '/notifications';
  static const String transactionDetail = '/transaction-detail';
  static const String payScan = '/pay/scan';
  static const String payEnterId = '/pay/enter-id';
  static const String payAmount = '/pay/amount';
  static const String payConfirm = '/pay/confirm';
  static const String paySuccess = '/pay/success';
  static const String payInsufficient = '/pay/insufficient';
  static const String payTooHigh = '/pay/too-high';
  static const String payMonthlyCap = '/pay/monthly-cap';
  static const String payMerchantNotFound = '/pay/merchant-not-found';
  static const String payUncertain = '/pay/uncertain';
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
  GetPage(
    name: Routes.home,
    // `arguments` = numéro de l'onglet à ouvrir (1 = Historique), 0 par défaut.
    page: () => MainShell(
      initialIndex: Get.arguments is int ? Get.arguments as int : 0,
    ),
  ),
  GetPage(name: Routes.becomeMerchant, page: () => const BecomeMerchantView()),
  GetPage(
    name: Routes.merchantStatus,
    page: () => MerchantStatusView(info: Get.arguments as MerchantInfo),
  ),
  GetPage(
    name: Routes.transactionDetail,
    page: () => TransactionDetailView(item: Get.arguments as TransactionItem),
  ),
  GetPage(name: Routes.notifications, page: () => const NotificationsView()),
  GetPage(name: Routes.profile, page: () => const ProfileView()),
  GetPage(name: Routes.changePin, page: () => const ChangePinView()),
  GetPage(name: Routes.budget, page: () => const BudgetView()),
  GetPage(name: Routes.merchantQr, page: () => const MerchantQrView()),
  GetPage(name: Routes.payScan, page: () => const ScanView()),
  GetPage(name: Routes.payEnterId, page: () => const EnterMerchantIdView()),
  GetPage(
    name: Routes.payAmount,
    page: () => AmountView(draft: Get.arguments as PaymentDraft),
  ),
  GetPage(
    name: Routes.payConfirm,
    page: () => ConfirmView(draft: Get.arguments as PaymentDraft),
  ),
  GetPage(
    name: Routes.paySuccess,
    page: () => PaymentSuccessView(receipt: Get.arguments as PaymentReceipt),
  ),
  GetPage(
    name: Routes.payInsufficient,
    page: () => InsufficientFundsView.fromArguments(Get.arguments),
  ),
  GetPage(
    name: Routes.payTooHigh,
    page: () => AmountTooHighView.fromArguments(Get.arguments),
  ),
  GetPage(
    name: Routes.payMonthlyCap,
    page: () => MonthlyCapView.fromArguments(Get.arguments),
  ),
  GetPage(
    name: Routes.payMerchantNotFound,
    page: () => MerchantNotFoundView(code: _text(Get.arguments) ?? ''),
  ),
  GetPage(
    name: Routes.payUncertain,
    page: () => UncertainPaymentView.fromArguments(Get.arguments),
  ),
  GetPage(
    name: Routes.comingSoon,
    page: () => ComingSoonView(title: _text(Get.arguments) ?? ''),
  ),
];
