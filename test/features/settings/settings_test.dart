// ignore_for_file: deprecated_member_use
import 'package:dartz/dartz.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:two_w/core/network/functions_client.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/core/preferences/app_preferences.dart';
import 'package:two_w/core/routes/routes.dart';
import 'package:two_w/features/home/models/merchant_info.dart';
import 'package:two_w/features/notifications/services/push_service.dart';
import 'package:two_w/features/settings/view/change_pin_view.dart';
import 'package:two_w/features/settings/view/settings_view.dart';
import 'package:two_w/features/settings/view_model/change_pin_view_model.dart';
import 'package:two_w/features/settings/view_model/settings_view_model.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_home_repository.dart';
import '../../support/fake_profile_push.dart';
import '../../support/pay_test_app.dart';

class _MockFunctions extends Mock implements FunctionsClient {}

class _MockMessaging extends Mock implements FirebaseMessaging {}

void main() {
  late FakeAuthRepository auth;
  late FakeHomeRepository home;
  late FakeProfileRepository profile;
  late FakePushService push;
  late AppPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = AppPreferences(await SharedPreferences.getInstance());
    auth = FakeAuthRepository();
    home = FakeHomeRepository();
    profile = FakeProfileRepository();
    push = FakePushService();
  });

  SettingsViewModel build() => SettingsViewModel(
    auth: auth,
    home: home,
    profileRepository: profile,
    preferences: prefs,
    push: push,
  );

  group('AppPreferences', () {
    test('notifications activées par défaut, réglage gardé', () async {
      expect(prefs.notificationsEnabled, isTrue);
      await prefs.setNotificationsEnabled(false);
      expect(prefs.notificationsEnabled, isFalse);
    });
  });

  group('SettingsViewModel', () {
    test('charge le compte et la demande marchand', () async {
      home.merchantResponse = const Right(
        MerchantInfo(
          status: MerchantStatus.validated,
          shopName: 'Boutique Ama',
          merchantCode: '2W-WW001',
        ),
      );
      final vm = build();
      await vm.load();

      expect(vm.hasLoaded, isTrue);
      expect(vm.profile?.name, 'Kofi Mensah');
      expect(vm.merchant?.merchantCode, '2W-WW001');
    });

    test(
      'couper les notifications retire le téléphone, les rallumer l\'inscrit',
      () async {
        final vm = build();
        await vm.load();

        await vm.setNotifications(false);
        expect(prefs.notificationsEnabled, isFalse);
        expect(push.unregisters, 1);

        await vm.setNotifications(false);
        expect(push.unregisters, 1);

        await vm.setNotifications(true);
        expect(prefs.notificationsEnabled, isTrue);
        expect(push.registers, 1);
      },
    );

    test('masquer le solde par défaut est gardé', () async {
      final vm = build();
      await vm.load();

      await vm.setBalanceHidden(false);

      expect(prefs.balanceHidden, isFalse);
    });

    test(
      'se déconnecter : push retiré puis session fermée, une seule fois',
      () async {
        final vm = build();
        await vm.load();

        await Future.wait([vm.signOut(), vm.signOut()]);

        expect(push.unregisters, 1);
        expect(auth.signOutCalls, 1);
      },
    );

    test('relit les réglages modifiés depuis l\'accueil', () async {
      final vm = build();
      await vm.load();
      await prefs.setBalanceHidden(false);

      await vm.load();

      expect(vm.balanceHidden, isFalse);
    });
  });

  group('Écran 27 · Paramètres', () {
    const routes = [
      Routes.profile,
      Routes.changePin,
      Routes.becomeMerchant,
      Routes.merchantStatus,
      Routes.login,
      Routes.comingSoon,
    ];

    Future<RouteLog> show(WidgetTester tester, {Size? size}) => pumpPayApp(
      tester,
      SettingsView(viewModel: build(), version: '1.0.0'),
      targets: routes,
      size: size ?? const Size(480, 1800),
    );

    testWidgets('rangées de la maquette, nom, numéro et version', (
      tester,
    ) async {
      await show(tester);

      expect(find.text('Paramètres'), findsOneWidget);
      expect(find.text('Kofi Mensah'), findsOneWidget);
      expect(find.text('+228 90 12 34 56'), findsOneWidget);
      for (final label in [
        'Changer mon code PIN',
        'Notifications',
        'Masquer le solde par défaut',
        'Mon compte marchand',
        'Langue',
        'Français',
        'Aide et contact',
        "Conditions d'utilisation",
        'Se déconnecter',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('2W · version 1.0.0'), findsOneWidget);
    });

    testWidgets('la carte du haut ouvre le profil', (tester) async {
      final log = await show(tester);

      await tester.tap(find.byKey(const ValueKey('profile_card')));
      await tester.pumpAndSettle();

      expect(log.visited, [Routes.profile]);
    });

    testWidgets('« Changer mon code PIN » ouvre l\'écran du PIN', (
      tester,
    ) async {
      final log = await show(tester);

      await tester.tap(find.byKey(const ValueKey('row_pin')));
      await tester.pumpAndSettle();

      expect(log.visited, [Routes.changePin]);
    });

    testWidgets('les deux interrupteurs enregistrent le réglage', (
      tester,
    ) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('switch_notifications')));
      await tester.pumpAndSettle();
      expect(prefs.notificationsEnabled, isFalse);
      expect(push.unregisters, 1);

      await tester.tap(find.byKey(const ValueKey('row_balance')));
      await tester.pumpAndSettle();
      expect(prefs.balanceHidden, isFalse);
    });

    testWidgets('compte marchand : sans demande, le formulaire', (
      tester,
    ) async {
      final log = await show(tester);

      expect(find.byKey(const ValueKey('merchant_badge')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('row_merchant')));
      await tester.pumpAndSettle();

      expect(log.visited, [Routes.becomeMerchant]);
    });

    testWidgets('compte marchand validé : badge, ID et état de la demande', (
      tester,
    ) async {
      home.merchantResponse = const Right(
        MerchantInfo(
          status: MerchantStatus.validated,
          shopName: 'Boutique Ama',
          merchantCode: '2W-WW001',
        ),
      );
      final log = await show(tester);

      expect(find.text('Validé'), findsOneWidget);
      expect(find.text('2W-WW001'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('row_merchant')));
      await tester.pumpAndSettle();
      expect(log.visited, [Routes.merchantStatus]);
    });

    for (final (status, label) in [
      (MerchantStatus.pending, 'En attente'),
      (MerchantStatus.rejected, 'Refusé'),
      (MerchantStatus.suspended, 'Suspendu'),
    ]) {
      testWidgets('badge « $label » sans ID', (tester) async {
        home.merchantResponse = Right(
          MerchantInfo(
            status: status,
            shopName: 'Boutique Ama',
            merchantCode: '2W-WW001',
          ),
        );
        await show(tester);

        expect(find.text(label), findsOneWidget);
        expect(find.byKey(const ValueKey('merchant_code')), findsNothing);
      });
    }

    testWidgets('« Langue » explique que seul le français existe', (
      tester,
    ) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('row_language')));
      await tester.pump();

      expect(find.textContaining('français'), findsWidgets);
    });

    testWidgets('« Conditions d\'utilisation » ouvre son écran', (
      tester,
    ) async {
      final log = await show(tester);

      await tester.tap(find.byKey(const ValueKey('row_terms')));
      await tester.pumpAndSettle();

      expect(log.visited, [Routes.comingSoon]);
    });

    testWidgets('se déconnecter : confirmation, puis écran de connexion', (
      tester,
    ) async {
      final log = await show(tester);

      await tester.tap(find.byKey(const ValueKey('logout')));
      await tester.pumpAndSettle();
      expect(find.text('Se déconnecter ?'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('logout_confirm')));
      await tester.pumpAndSettle();

      expect(auth.signOutCalls, 1);
      expect(push.unregisters, 1);
      expect(log.visited, [Routes.login]);
    });

    testWidgets('annuler la déconnexion ne déconnecte pas', (tester) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('logout')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('logout_cancel')));
      await tester.pumpAndSettle();

      expect(auth.signOutCalls, 0);
    });

    testWidgets('320 px avec un long nom et un long ID : aucun débordement', (
      tester,
    ) async {
      home.merchantResponse = const Right(
        MerchantInfo(
          status: MerchantStatus.validated,
          shopName: 'Boutique',
          merchantCode: '2W-WW0000000123',
        ),
      );
      await show(tester, size: const Size(480, 1800));
      expect(tester.takeException(), isNull);
    });
  });

  group('ChangePinViewModel', () {
    late List<(String, String)> calls;
    late Either<NetworkError, Unit> response;

    setUp(() {
      calls = [];
      response = const Right(unit);
    });

    ChangePinViewModel build() => ChangePinViewModel(
      submit: (current, next) async {
        calls.add((current, next));
        return response;
      },
    );

    Future<void> type(ChangePinViewModel vm, String digits) async {
      for (final d in digits.split('')) {
        vm.addDigit(d);
      }
      await Future<void>.delayed(Duration.zero);
    }

    test('trois étapes puis envoi à l\'API', () async {
      final vm = build();
      var succeeded = false;
      vm.onEvent = (_, _) => succeeded = true;

      await type(vm, '1234');
      expect(vm.step, ChangePinStep.choose);
      await type(vm, '5678');
      expect(vm.step, ChangePinStep.confirm);
      await type(vm, '5678');

      expect(calls, [('1234', '5678')]);
      expect(vm.isDone, isTrue);
      expect(succeeded, isTrue);
    });

    test(
      'effacer retire un chiffre, et les chiffres en trop sont ignorés',
      () async {
        final vm = build();

        vm.addDigit('1');
        vm.addDigit('2');
        vm.deleteDigit();
        expect(vm.entry, '1');
        await type(vm, '2345');
        expect(vm.step, ChangePinStep.choose);
      },
    );

    test('nouveau PIN identique à l\'actuel : refusé tout de suite', () async {
      final vm = build();
      await type(vm, '1234');
      await type(vm, '1234');

      expect(vm.step, ChangePinStep.choose);
      expect(vm.message, contains('différent'));
      expect(calls, isEmpty);
    });

    test('confirmation différente : on recommence au nouveau PIN', () async {
      final vm = build();
      await type(vm, '1234');
      await type(vm, '5678');
      await type(vm, '5679');

      expect(vm.step, ChangePinStep.choose);
      expect(vm.message, contains('différents'));
      expect(calls, isEmpty);
    });

    test(
      'PIN actuel faux : retour à la première étape avec le message du serveur',
      () async {
        response = const Left(
          NetworkError(
            id: 'pin_incorrect',
            message: 'Le code saisi n\'est pas le bon.',
          ),
        );
        final vm = build();
        await type(vm, '1234');
        await type(vm, '5678');
        await type(vm, '5678');

        expect(vm.step, ChangePinStep.current);
        expect(vm.message, 'Le code saisi n\'est pas le bon.');
        expect(vm.isDone, isFalse);
      },
    );

    test('compte bloqué : retour à la première étape', () async {
      response = const Left(
        NetworkError(
          id: 'account_locked',
          message: 'Compte bloqué 15 minutes.',
        ),
      );
      final vm = build();
      await type(vm, '1234');
      await type(vm, '5678');
      await type(vm, '5678');

      expect(vm.step, ChangePinStep.current);
    });

    test(
      'autre refus : on garde le PIN actuel et on redemande le nouveau',
      () async {
        response = const Left(
          NetworkError(
            id: 'new_pin_same_as_current',
            message: 'Choisissez un autre PIN.',
          ),
        );
        final vm = build();
        await type(vm, '1234');
        await type(vm, '5678');
        await type(vm, '5678');

        expect(vm.step, ChangePinStep.choose);
        expect(vm.message, 'Choisissez un autre PIN.');

        response = const Right(unit);
        await type(vm, '9999');
        await type(vm, '9999');
        expect(calls.last, ('1234', '9999'));
      },
    );
  });

  group('Écran « Changer mon code PIN »', () {
    testWidgets('le parcours complet avec le clavier du téléphone', (
      tester,
    ) async {
      final calls = <(String, String)>[];
      final log = await pumpPayApp(
        tester,
        ChangePinView(
          viewModel: ChangePinViewModel(
            submit: (c, n) async {
              calls.add((c, n));
              return const Right(unit);
            },
          ),
        ),
        targets: [Routes.home],
      );
      expect(log.visited, isEmpty);
      expect(find.text('Étape 1 sur 3'), findsOneWidget);
      expect(find.text('Votre PIN actuel'), findsOneWidget);

      Future<void> enter(String digits) async {
        for (var i = 1; i <= digits.length; i++) {
          await tester.enterText(
            find.byKey(const ValueKey('pin_input')),
            digits.substring(0, i),
          );
          await tester.pump();
        }
        await tester.pumpAndSettle();
      }

      await enter('1234');
      expect(find.text('Étape 2 sur 3'), findsOneWidget);
      await enter('5678');
      expect(find.text('Étape 3 sur 3'), findsOneWidget);
      await enter('5678');

      expect(calls, [('1234', '5678')]);
    });

    testWidgets('320 px : aucun débordement', (tester) async {
      await pumpPayApp(
        tester,
        ChangePinView(
          viewModel: ChangePinViewModel(
            submit: (_, _) async => const Right(unit),
          ),
        ),
        size: const Size(480, 854),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('FirebasePushService.unregister', () {
    test('retire le jeton de l\'API', () async {
      final functions = _MockFunctions();
      final messaging = _MockMessaging();
      when(
        () => messaging.getToken(),
      ).thenAnswer((_) async => 'token-abcdefghijklmnopqrstuvwxyz');
      when(
        () => functions.call('unregisterDevice', any()),
      ).thenAnswer((_) async => const Right({'ok': true}));

      await FirebasePushService(
        functions: functions,
        messaging: messaging,
      ).unregister();

      verify(
        () => functions.call('unregisterDevice', {
          'token': 'token-abcdefghijklmnopqrstuvwxyz',
        }),
      ).called(1);
    });

    test('une panne n\'empêche pas la déconnexion', () async {
      final messaging = _MockMessaging();
      when(
        () => messaging.getToken(),
      ).thenThrow(Exception('pas de Play Services'));

      await expectLater(
        FirebasePushService(
          functions: _MockFunctions(),
          messaging: messaging,
        ).unregister(),
        completes,
      );
    });
  });
}
