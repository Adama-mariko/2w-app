import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:two_w/core/localization/app_localization.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/core/preferences/app_preferences.dart';
import 'package:two_w/core/theme/app_theme.dart';
import 'package:two_w/features/auth/models/user_profile.dart';
import 'package:two_w/features/home/models/merchant_info.dart';
import 'package:two_w/features/home/models/transaction_item.dart';
import 'package:two_w/features/home/view/home_view.dart';
import 'package:two_w/features/home/view_model/home_view_model.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_home_repository.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeHomeRepository home;
  late AppPreferences preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = AppPreferences(await SharedPreferences.getInstance());
    auth = FakeAuthRepository();
    home = FakeHomeRepository();
  });

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(480, 2000);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);

    final viewModel = HomeViewModel(
      auth: auth,
      home: home,
      preferences: preferences,
      clock: () => DateTime.utc(2026, 12, 31, 14),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: appLocale,
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(body: HomeView(viewModel: viewModel)),
      ),
    );
    await tester.pumpAndSettle();
  }

  UserProfile profile({int balance = 0}) =>
      UserProfile.fromJson({...testProfile.toJson(), 'balance': balance});

  TransactionItem tx(
    String id, {
    required bool credit,
    required String title,
    int amount = 5000,
  }) => TransactionItem(
    id: id,
    kind: TransactionKind.qrPayment,
    direction: credit
        ? TransactionDirection.credit
        : TransactionDirection.debit,
    amount: amount,
    title: title,
    createdAt: DateTime.utc(2026, 12, 31, 10, 42),
  );

  testWidgets('écran 8 · client à 0 FCFA : message de crédit et liste vide', (
    tester,
  ) async {
    await show(tester);

    expect(find.text('Compte 2W'), findsOneWidget);
    expect(find.text('Client · 2W-US001'), findsOneWidget);
    expect(
      find.text(
        'Votre solde est de 0 FCFA. World-Wallet va créditer votre compte.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('no_transactions')), findsOneWidget);
    expect(find.byKey(const ValueKey('card_qr')), findsNothing);
    expect(find.byKey(const ValueKey('pending_banner')), findsNothing);
  });

  testWidgets('écran 7 · marchand validé : ID marchand, QR, solde masquable', (
    tester,
  ) async {
    auth.profileResponse = Right(profile(balance: 12500));
    home.merchantResponse = const Right(
      MerchantInfo(
        status: MerchantStatus.validated,
        shopName: 'Boutique Ama',
        merchantCode: '2W-WW001',
      ),
    );
    home.transactionsResponse = Right([
      tx('t1', credit: true, title: 'Kofi Mensah'),
      tx('t2', credit: false, title: 'Chez Mama Afi', amount: 2500),
    ]);
    await show(tester);

    expect(find.text('2W-WW001'), findsOneWidget);
    expect(find.byKey(const ValueKey('card_qr')), findsOneWidget);
    // Solde masqué au départ, l'œil l'affiche.
    expect(find.text('••••••'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('balance_toggle')));
    await tester.pump();
    expect(find.text('12\u00A0500\u00A0FCFA'), findsOneWidget);
    // Plus de message « solde à 0 » : le solde n'est pas nul.
    expect(find.textContaining('World-Wallet va créditer'), findsNothing);

    expect(find.text('Kofi Mensah'), findsOneWidget);
    expect(find.text('Paiement reçu · 10:42'), findsOneWidget);
    expect(find.text('+\u00A05\u00A0000\u00A0F'), findsOneWidget);
    expect(find.text('Chez Mama Afi'), findsOneWidget);
    expect(find.text('−\u00A02\u00A0500\u00A0F'), findsOneWidget);
  });

  testWidgets('écran 9 · en attente : bandeau « Validation en cours »', (
    tester,
  ) async {
    home.merchantResponse = const Right(
      MerchantInfo(status: MerchantStatus.pending, shopName: 'Boutique Ama'),
    );
    await show(tester);

    expect(find.byKey(const ValueKey('pending_banner')), findsOneWidget);
    expect(find.text('Validation en cours'), findsOneWidget);
    expect(
      find.textContaining('« Boutique Ama » est en cours de validation'),
      findsOneWidget,
    );
    // L'ID et le QR n'apparaissent pas tant que ce n'est pas validé.
    expect(find.byKey(const ValueKey('card_qr')), findsNothing);
  });

  testWidgets('« Transférer » reste visible avec le badge « Indisponible »', (
    tester,
  ) async {
    await show(tester);

    expect(find.text('Transférer'), findsOneWidget);
    expect(find.byKey(const ValueKey('unavailable_badge')), findsOneWidget);
    expect(find.text('Indisponible'), findsOneWidget);
  });

  testWidgets(
    'raccourcis : « Onboarding marchand » disparaît pour un marchand validé',
    (tester) async {
      await show(tester);
      expect(find.text('Onboarding\nmarchand'), findsOneWidget);
      expect(find.text('Payer\nQR code'), findsOneWidget);
      expect(find.text('Saisie\nID'), findsOneWidget);
      expect(find.text('Budget'), findsOneWidget);
      expect(find.text('Partager\nQR code'), findsOneWidget);
    },
  );

  testWidgets('marchand validé : plus de raccourci « Onboarding marchand »', (
    tester,
  ) async {
    home.merchantResponse = const Right(
      MerchantInfo(
        status: MerchantStatus.validated,
        shopName: 'Boutique Ama',
        merchantCode: '2W-WW001',
      ),
    );
    await show(tester);

    expect(find.text('Onboarding\nmarchand'), findsNothing);
  });

  testWidgets('en-tête : « 2W » à gauche, cloche puis photo à droite', (
    tester,
  ) async {
    await show(tester);

    final logo = tester.getTopLeft(find.text('2W').first).dx;
    final bell = tester.getCenter(find.byKey(const ValueKey('home_bell'))).dx;
    final avatar = tester
        .getCenter(find.byKey(const ValueKey('home_avatar')))
        .dx;
    expect(logo, lessThan(bell));
    expect(bell, lessThan(avatar));
  });

  testWidgets('la cloche affiche les notifications non lues', (tester) async {
    home.unreadResponse = const Right(3);
    await show(tester);

    expect(find.byKey(const ValueKey('home_bell_badge')), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('dix notifications ou plus : « 9+ »', (tester) async {
    home.unreadResponse = const Right(10);
    await show(tester);

    expect(find.text('9+'), findsOneWidget);
  });

  testWidgets('pas de pastille quand tout est lu', (tester) async {
    await show(tester);

    expect(find.byKey(const ValueKey('home_bell_badge')), findsNothing);
  });

  testWidgets('hors ligne : message discret avec les dernières données', (
    tester,
  ) async {
    home.unreadResponse = Left(
      const NetworkError(id: 'network_unavailable', message: 'x'),
    );
    await show(tester);

    expect(find.byKey(const ValueKey('offline_notice')), findsOneWidget);
  });
}
