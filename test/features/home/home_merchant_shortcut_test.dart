import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:two_w/core/localization/app_localization.dart';
import 'package:two_w/core/preferences/app_preferences.dart';
import 'package:two_w/core/routes/routes.dart';
import 'package:two_w/core/theme/app_theme.dart';
import 'package:two_w/features/home/models/merchant_info.dart';
import 'package:two_w/features/home/models/transaction_item.dart';
import 'package:two_w/features/home/view/home_view.dart';
import 'package:two_w/features/home/view_model/home_view_model.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_home_repository.dart';

void main() {
  late FakeHomeRepository home;
  late AppPreferences preferences;
  Object? receivedArguments;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = AppPreferences(await SharedPreferences.getInstance());
    home = FakeHomeRepository();
    receivedArguments = null;
  });

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(480, 2000);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        locale: appLocale,
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(
          body: HomeView(
            viewModel: HomeViewModel(
              auth: FakeAuthRepository(),
              home: home,
              preferences: preferences,
            ),
          ),
        ),
        getPages: [
          GetPage(
            name: Routes.payScan,
            page: () => const Scaffold(body: Text('scanner')),
          ),
          GetPage(
            name: Routes.transactionDetail,
            page: () {
              receivedArguments = Get.arguments;
              return const Scaffold(body: Text('detail'));
            },
          ),
          GetPage(
            name: Routes.budget,
            page: () => const Scaffold(body: Text('budget')),
          ),
          GetPage(
            name: Routes.payEnterId,
            page: () => const Scaffold(body: Text('saisie')),
          ),
          GetPage(
            name: Routes.becomeMerchant,
            page: () => const Scaffold(body: Text('formulaire')),
          ),
          GetPage(
            name: Routes.merchantStatus,
            page: () {
              receivedArguments = Get.arguments;
              return const Scaffold(body: Text('statut'));
            },
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sans demande : « Onboarding marchand » ouvre le formulaire', (
    tester,
  ) async {
    await show(tester);

    await tester.tap(find.text('Onboarding\nmarchand'));
    await tester.pumpAndSettle();

    expect(find.text('formulaire'), findsOneWidget);
  });

  testWidgets('demande refusée : le raccourci ouvre l\'état avec le motif', (
    tester,
  ) async {
    const rejected = MerchantInfo(
      status: MerchantStatus.rejected,
      shopName: 'Boutique Ama',
      rejectionReason: 'CNI floue',
    );
    home.merchantResponse = const Right(rejected);
    await show(tester);

    await tester.tap(find.text('Onboarding\nmarchand'));
    await tester.pumpAndSettle();

    expect(find.text('statut'), findsOneWidget);
    expect(receivedArguments, rejected);
  });

  testWidgets('au retour, l\'accueil relit les données', (tester) async {
    await show(tester);
    final before = home.loads;

    await tester.tap(find.text('Onboarding\nmarchand'));
    await tester.pumpAndSettle();
    Get.back<void>();
    await tester.pumpAndSettle();

    expect(home.loads, greaterThan(before));
  });

  testWidgets('« Payer QR code » ouvre le scanner', (tester) async {
    await show(tester);

    await tester.tap(find.text('Payer\nQR code'));
    await tester.pumpAndSettle();

    expect(find.text('scanner'), findsOneWidget);
  });

  testWidgets('« Saisie ID » ouvre la saisie de l\'ID marchand', (
    tester,
  ) async {
    await show(tester);

    await tester.tap(find.text('Saisie\nID'));
    await tester.pumpAndSettle();

    expect(find.text('saisie'), findsOneWidget);
  });

  testWidgets('toucher une transaction de l\'accueil ouvre son détail', (
    tester,
  ) async {
    final item = TransactionItem(
      id: 't1',
      kind: TransactionKind.qrPayment,
      direction: TransactionDirection.credit,
      amount: 5000,
      title: 'Kofi Mensah',
      createdAt: DateTime.utc(2026, 12, 31, 10, 42),
    );
    home.transactionsResponse = Right([item]);
    await show(tester);

    await tester.tap(find.text('Kofi Mensah'));
    await tester.pumpAndSettle();

    expect(find.text('detail'), findsOneWidget);
    expect(receivedArguments, item);
  });

  testWidgets('« Budget » ouvre le tableau de bord', (tester) async {
    await show(tester);

    await tester.tap(find.text('Budget'));
    await tester.pumpAndSettle();

    expect(find.text('budget'), findsOneWidget);
  });
}
