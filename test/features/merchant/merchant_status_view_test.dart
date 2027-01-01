import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/localization/app_localization.dart';
import 'package:two_w/core/theme/app_theme.dart';
import 'package:two_w/features/home/models/merchant_info.dart';
import 'package:two_w/features/merchant/view/merchant_status_view.dart';

void main() {
  Future<void> show(WidgetTester tester, MerchantInfo info) async {
    tester.view.physicalSize = const Size(480, 854);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: appLocale,
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: MerchantStatusView(info: info),
      ),
    );
  }

  testWidgets('écran 21 · demande envoyée : aucun ID avant la validation', (
    tester,
  ) async {
    await show(
      tester,
      const MerchantInfo(
        status: MerchantStatus.pending,
        shopName: 'Boutique Ama',
      ),
    );

    expect(find.text('Demande envoyée'), findsOneWidget);
    expect(
      find.text('Votre demande est en cours de validation.'),
      findsOneWidget,
    );
    expect(find.text('Boutique Ama'), findsOneWidget);
    expect(find.text('En attente'), findsOneWidget);
    expect(find.text('Attribué à la validation'), findsOneWidget);
    expect(find.text("Retour à l'accueil"), findsOneWidget);
  });

  testWidgets('écran 22 · activé : nom et ID marchand attribué', (
    tester,
  ) async {
    await show(
      tester,
      const MerchantInfo(
        status: MerchantStatus.validated,
        shopName: 'Boutique Ama',
        merchantCode: '2W-WW001',
      ),
    );

    expect(find.text('Vous êtes marchand !'), findsOneWidget);
    expect(find.text('Boutique Ama'), findsOneWidget);
    expect(find.text('2W-WW001'), findsOneWidget);
    expect(find.text('Voir mon QR code'), findsOneWidget);
  });

  testWidgets(
    'écran 23 · refusé : motif de l\'équipe, contact et nouvelle demande',
    (tester) async {
      await show(
        tester,
        const MerchantInfo(
          status: MerchantStatus.rejected,
          shopName: 'Boutique Ama',
          rejectionReason: 'La photo de la CNI verso est floue.',
        ),
      );

      expect(find.text('Demande refusée'), findsOneWidget);
      expect(
        find.textContaining('« Boutique Ama » n\'a pas été acceptée'),
        findsOneWidget,
      );
      expect(find.text("MOTIF DONNÉ PAR L'ÉQUIPE"), findsOneWidget);
      expect(find.text('La photo de la CNI verso est floue.'), findsOneWidget);
      expect(find.byKey(const ValueKey('contact')), findsOneWidget);
      expect(find.byKey(const ValueKey('retry')), findsOneWidget);
    },
  );

  testWidgets('refusé sans motif : pas d\'encadré vide', (tester) async {
    await show(
      tester,
      const MerchantInfo(status: MerchantStatus.rejected, shopName: 'X'),
    );

    expect(find.byKey(const ValueKey('rejection_reason')), findsNothing);
  });

  testWidgets('compte suspendu : message et contact', (tester) async {
    await show(
      tester,
      const MerchantInfo(
        status: MerchantStatus.suspended,
        shopName: 'Boutique Ama',
      ),
    );

    expect(find.text('Compte marchand suspendu'), findsOneWidget);
    expect(find.byKey(const ValueKey('contact')), findsOneWidget);
  });
}
