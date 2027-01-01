import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:two_w/core/localization/app_localization.dart';
import 'package:two_w/core/routes/routes.dart';
import 'package:two_w/core/theme/app_theme.dart';

/// Les arguments reçus par chaque écran « cible » de navigation.
class RouteLog {
  final Map<String, Object?> arguments = {};
  final List<String> visited = [];
}

/// Une appli de test : [home] sur un téléphone de 320 × 800, et des écrans « cibles » qui se
/// contentent d'afficher leur nom (pour vérifier où l'on va et avec quels arguments).
Future<RouteLog> pumpPayApp(
  WidgetTester tester,
  Widget home, {
  List<String> targets = const [
    Routes.payAmount,
    Routes.payConfirm,
    Routes.paySuccess,
    Routes.payMerchantNotFound,
    Routes.payEnterId,
    Routes.payScan,
    Routes.payInsufficient,
    Routes.payTooHigh,
    Routes.payMonthlyCap,
    Routes.payUncertain,
    Routes.pinIncorrect,
    Routes.accountLocked,
    Routes.accountBlocked,
    Routes.login,
    Routes.home,
    Routes.comingSoon,
  ],
  Size size = const Size(480, 1200),
}) async {
  // L'état de navigation de GetX est global : on repart de zéro à chaque test.
  Get.reset();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.5;
  addTearDown(tester.view.reset);
  addTearDown(Get.reset);

  final log = RouteLog();
  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.light,
      locale: appLocale,
      supportedLocales: appSupportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      home: home,
      getPages: [
        for (final route in targets)
          GetPage(
            name: route,
            page: () {
              log.arguments[route] = Get.arguments;
              log.visited.add(route);
              return Scaffold(body: Text('cible $route'));
            },
          ),
      ],
    ),
  );
  await tester.pumpAndSettle();
  return log;
}
