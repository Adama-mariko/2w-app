import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:two_w/core/localization/app_localization.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/core/routes/routes.dart';
import 'package:two_w/core/theme/app_theme.dart';
import 'package:two_w/features/home/models/merchant_info.dart';
import 'package:two_w/features/merchant/view/become_merchant_view.dart';
import 'package:two_w/features/merchant/view_model/become_merchant_view_model.dart';

import '../../support/fake_merchant.dart';

void main() {
  late FakeMerchantRepository repository;
  late FakePhotoService photos;
  Object? statusArguments;

  setUp(() {
    repository = FakeMerchantRepository();
    photos = FakePhotoService()..next = tinyJpeg;
    statusArguments = null;
  });

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(480, 1800);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        locale: appLocale,
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: BecomeMerchantView(
          viewModel: BecomeMerchantViewModel(
            repository: repository,
            photos: photos,
          ),
        ),
        getPages: [
          GetPage(
            name: Routes.merchantStatus,
            page: () {
              statusArguments = Get.arguments;
              return const Scaffold(body: Text('statut'));
            },
          ),
        ],
      ),
    );
  }

  Future<void> addPiece(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(ValueKey(key)));
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('source_gallery')));
    await tester.pumpAndSettle();
  }

  bool sendEnabled(WidgetTester tester) =>
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('send_merchant')))
          .onPressed !=
      null;

  Future<void> fillText(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const ValueKey('shop_name')),
      'Boutique Ama',
    );
    await tester.enterText(
      find.byKey(const ValueKey('location')),
      'Grand Marché, Lomé',
    );
    await tester.pump();
  }

  testWidgets(
    'écran 20 : titre, champs, 3 pièces, mention de confidentialité',
    (tester) async {
      await show(tester);

      expect(find.text('Devenir marchand'), findsOneWidget);
      expect(find.text('Encaissez avec votre QR code 2W.'), findsOneWidget);
      expect(find.text('CNI recto'), findsOneWidget);
      expect(find.text('CNI verso'), findsOneWidget);
      expect(find.text('Votre photo'), findsOneWidget);
      expect(find.text('Prendre une photo'), findsOneWidget);
      expect(
        find.text("Vos documents ne sont visibles que par l'équipe 2W."),
        findsOneWidget,
      );
      expect(sendEnabled(tester), isFalse);
    },
  );

  testWidgets(
    'chaque pièce ajoutée affiche « Ajoutée » ; Envoyer s\'active au 3e',
    (tester) async {
      await show(tester);
      await fillText(tester);

      await addPiece(tester, 'piece_id_front');
      expect(find.byKey(const ValueKey('piece_added')), findsOneWidget);
      await addPiece(tester, 'piece_id_back');
      expect(sendEnabled(tester), isFalse);
      await addPiece(tester, 'piece_photo');

      expect(find.byKey(const ValueKey('piece_added')), findsNWidgets(3));
      expect(sendEnabled(tester), isTrue);
    },
  );

  testWidgets(
    'Envoyer : la demande part puis l\'écran « Demande envoyée » s\'ouvre',
    (tester) async {
      await show(tester);
      await fillText(tester);
      await addPiece(tester, 'piece_id_front');
      await addPiece(tester, 'piece_id_back');
      await addPiece(tester, 'piece_photo');

      await tester.ensureVisible(find.byKey(const ValueKey('send_merchant')));
      await tester.tap(find.byKey(const ValueKey('send_merchant')));
      await tester.pumpAndSettle();

      expect(repository.submits, 1);
      expect(find.text('statut'), findsOneWidget);
      final info = statusArguments as MerchantInfo;
      expect(info.status, MerchantStatus.pending);
      expect(info.shopName, 'Boutique Ama');
    },
  );

  testWidgets('échec : message d\'erreur et on reste sur le formulaire', (
    tester,
  ) async {
    repository.response = Left(NetworkError.unavailable());
    await show(tester);
    await fillText(tester);
    await addPiece(tester, 'piece_id_front');
    await addPiece(tester, 'piece_id_back');
    await addPiece(tester, 'piece_photo');

    await tester.ensureVisible(find.byKey(const ValueKey('send_merchant')));
    await tester.tap(find.byKey(const ValueKey('send_merchant')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('merchant_error')), findsOneWidget);
    expect(find.text('statut'), findsNothing);
    expect(sendEnabled(tester), isTrue);
  });
}
