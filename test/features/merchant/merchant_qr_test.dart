import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/core/routes/routes.dart';
import 'package:two_w/features/home/models/merchant_info.dart';
import 'package:two_w/features/merchant/services/qr_poster.dart';
import 'package:two_w/features/merchant/view/merchant_qr_view.dart';
import 'package:two_w/features/merchant/view_model/merchant_qr_view_model.dart';
import 'package:two_w/features/pay/models/merchant_code.dart';

import '../../support/fake_home_repository.dart';
import '../../support/fake_qr_sharer.dart';
import '../../support/pay_test_app.dart';

const _validated = MerchantInfo(
  status: MerchantStatus.validated,
  shopName: 'Boutique Ama',
  location: 'Grand Marché',
  merchantCode: '2W-WW001',
);

void main() {
  late FakeHomeRepository home;
  late FakeQrSharer sharer;

  setUp(() {
    home = FakeHomeRepository();
    sharer = FakeQrSharer();
  });

  MerchantQrViewModel build() =>
      MerchantQrViewModel(home: home, sharer: sharer);

  group('États du ViewModel', () {
    test('avant le chargement : « chargement »', () {
      expect(build().state, MerchantQrState.loading);
    });

    for (final (status, expected) in [
      (MerchantStatus.pending, MerchantQrState.pending),
      (MerchantStatus.rejected, MerchantQrState.rejected),
      (MerchantStatus.suspended, MerchantQrState.suspended),
      (MerchantStatus.validated, MerchantQrState.validated),
    ]) {
      test('demande « ${status.name} » : ${expected.name}', () async {
        home.merchantResponse = Right(
          MerchantInfo(
            status: status,
            shopName: 'Boutique Ama',
            merchantCode: '2W-WW001',
          ),
        );
        final vm = build();
        await vm.load();

        expect(vm.state, expected);
      });
    }

    test('pas de demande : pas de QR code', () async {
      final vm = build();
      await vm.load();

      expect(vm.state, MerchantQrState.notMerchant);
    });

    test('un marchand « validé » sans ID n\'a jamais de QR vide', () async {
      home.merchantResponse = const Right(
        MerchantInfo(status: MerchantStatus.validated, shopName: 'X'),
      );
      final vm = build();
      await vm.load();

      expect(vm.state, MerchantQrState.pending);
    });

    test(
      'le QR code contient l\'ID marchand, que le scanner sait relire',
      () async {
        home.merchantResponse = const Right(_validated);
        final vm = build();
        await vm.load();

        expect(vm.code, '2W-WW001');
        expect(merchantCodeFromQr(vm.code), '2W-WW001');
      },
    );

    test('partager et imprimer envoient le bon marchand', () async {
      home.merchantResponse = const Right(_validated);
      final vm = build();
      await vm.load();

      await vm.share();
      await vm.printOrSave();

      expect(sharer.shared, [('2W-WW001', 'Boutique Ama')]);
      expect(sharer.printed, [('2W-WW001', 'Boutique Ama')]);
    });

    test('sans QR valide, rien n\'est partagé', () async {
      home.merchantResponse = const Right(
        MerchantInfo(status: MerchantStatus.pending, shopName: 'X'),
      );
      final vm = build();
      await vm.load();

      await vm.share();

      expect(sharer.shared, isEmpty);
    });

    test('un échec de partage affiche un message', () async {
      home.merchantResponse = const Right(_validated);
      sharer.failure = Exception('boom');
      final vm = build();
      await vm.load();

      await vm.share();

      expect(vm.error, contains('partage'));
      expect(vm.isBusy, isFalse);
    });

    test('hors ligne sans cache : on reste sur « pas de QR »', () async {
      home.merchantResponse = Left(NetworkError.unavailable());
      final vm = build();
      await vm.load();

      expect(vm.state, MerchantQrState.notMerchant);
    });
  });

  group('Écran 24', () {
    Future<RouteLog> show(
      WidgetTester tester, {
      MerchantInfo? merchant = _validated,
      bool showBack = true,
    }) {
      home.merchantResponse = Right(merchant);
      return pumpPayApp(
        tester,
        MerchantQrView(showBack: showBack, viewModel: build()),
        targets: [Routes.becomeMerchant, Routes.merchantStatus],
      );
    }

    testWidgets('marchand validé : nom, ID, QR code, boutons', (tester) async {
      await show(tester);

      expect(find.text('Mon QR code'), findsOneWidget);
      expect(find.text('Boutique Ama'), findsOneWidget);
      expect(find.text('2W-WW001'), findsOneWidget);
      expect(find.byKey(const ValueKey('qr_image')), findsOneWidget);
      expect(find.text('Scannez pour payer avec 2W'), findsOneWidget);
      expect(find.text('Partager sur WhatsApp'), findsOneWidget);
      expect(find.text('Télécharger / imprimer'), findsOneWidget);
    });

    testWidgets('le QR code est bien affiché', (tester) async {
      await show(tester);

      expect(find.byType(QrImageView), findsOneWidget);
    });

    testWidgets('« Partager sur WhatsApp » partage ce marchand', (
      tester,
    ) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('qr_share')));
      await tester.pumpAndSettle();

      expect(sharer.shared, [('2W-WW001', 'Boutique Ama')]);
    });

    testWidgets('« Télécharger / imprimer » lance l\'impression', (
      tester,
    ) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('qr_print')));
      await tester.pumpAndSettle();

      expect(sharer.printed, [('2W-WW001', 'Boutique Ama')]);
    });

    testWidgets('sans demande : invite à devenir marchand', (tester) async {
      final log = await show(tester, merchant: null);

      expect(find.text('Pas encore marchand'), findsOneWidget);
      expect(find.byKey(const ValueKey('qr_image')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('become_merchant')));
      await tester.pumpAndSettle();
      expect(log.visited, [Routes.becomeMerchant]);
    });

    testWidgets(
      'demande en attente : pas de QR code, renvoie vers la demande',
      (tester) async {
        final log = await show(
          tester,
          merchant: const MerchantInfo(
            status: MerchantStatus.pending,
            shopName: 'Boutique Ama',
          ),
        );

        expect(find.text('En attente de validation'), findsOneWidget);
        expect(find.byKey(const ValueKey('qr_image')), findsNothing);

        await tester.tap(find.byKey(const ValueKey('see_request')));
        await tester.pumpAndSettle();
        expect(log.visited, [Routes.merchantStatus]);
      },
    );

    testWidgets('demande refusée : pas de QR code', (tester) async {
      await show(
        tester,
        merchant: const MerchantInfo(
          status: MerchantStatus.rejected,
          shopName: 'Boutique Ama',
        ),
      );

      expect(find.text('Demande refusée'), findsOneWidget);
      expect(find.byKey(const ValueKey('qr_image')), findsNothing);
    });

    testWidgets('compte suspendu : QR désactivé, contact', (tester) async {
      await show(
        tester,
        merchant: const MerchantInfo(
          status: MerchantStatus.suspended,
          shopName: 'Boutique Ama',
        ),
      );

      expect(find.text('Compte marchand suspendu'), findsOneWidget);
      expect(find.byKey(const ValueKey('qr_image')), findsNothing);
      expect(find.byKey(const ValueKey('contact')), findsOneWidget);
    });

    testWidgets('dans l\'onglet : pas de flèche de retour', (tester) async {
      await show(tester, showBack: false);

      expect(find.byType(BackButton), findsNothing);
    });

    testWidgets('écran de 320 px sur 569 : aucun débordement', (tester) async {
      home.merchantResponse = const Right(_validated);
      await pumpPayApp(
        tester,
        MerchantQrView(viewModel: build()),
        size: const Size(480, 854),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('Affiche à partager', () {
    test('produit un PNG 1080 × 1440', () async {
      final png = await buildQrPoster(
        merchantCode: '2W-WW001',
        shopName: 'Boutique Ama',
      );

      expect(png.sublist(0, 4), Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]));
      final decoded = img.decodePng(png)!;
      expect((decoded.width, decoded.height), (1080, 1440));
    });

    test('supporte un nom de boutique très long', () async {
      final png = await buildQrPoster(
        merchantCode: '2W-WW0012',
        shopName: 'Boutique de la Grande Rue du Marché Central de Lomé Nord',
      );

      expect(png, isNotEmpty);
    });

    test('le logo 2W existe et se charge', () async {
      final logo = await loadQrLogo();

      expect(logo.width, greaterThan(0));
    });
  });
}
