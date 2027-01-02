import 'package:dartz/dartz.dart' show Right;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/localization/app_localization.dart';
import 'package:two_w/core/network/network_injection_container.dart';
import 'package:two_w/core/theme/app_theme.dart';
import 'package:two_w/features/auth/repositories/auth_repository.dart';
import 'package:two_w/features/auth/view/account_blocked_view.dart';
import 'package:two_w/features/auth/view/account_locked_view.dart';
import 'package:two_w/features/auth/view/login_view.dart';
import 'package:two_w/features/auth/view/pin_incorrect_view.dart';
import 'package:two_w/features/auth/view/register_view.dart';
import 'package:two_w/features/auth/widgets/pin_dots.dart';
import 'package:two_w/features/auth/widgets/pin_entry.dart';

import '../../support/fake_auth_repository.dart';

String phoneText(WidgetTester tester) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.byKey(const ValueKey('register_phone')),
        matching: find.byType(EditableText),
      ),
    )
    .controller
    .text;

Widget app(Widget child) => MaterialApp(
  theme: AppTheme.light,
  locale: appLocale,
  supportedLocales: appSupportedLocales,
  localizationsDelegates: appLocalizationsDelegates,
  home: child,
);

void main() {
  loginViewTests();

  group('PinEntry', () {
    Widget harness(
      List<String> digits,
      void Function() onDelete, {
      bool enabled = true,
    }) => app(
      Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => PinEntry(
            filled: digits.length,
            enabled: enabled,
            onDigit: (d) => setState(() => digits.add(d)),
            onDelete: () => setState(() {
              onDelete();
              digits.removeLast();
            }),
          ),
        ),
      ),
    );

    testWidgets('envoie les chiffres tapés et l\'effacement', (tester) async {
      final digits = <String>[];
      var deletes = 0;
      await tester.pumpWidget(harness(digits, () => deletes++));

      await tester.enterText(find.byKey(const ValueKey('pin_input')), '70');
      await tester.pump();
      expect(digits, ['7', '0']);

      await tester.enterText(find.byKey(const ValueKey('pin_input')), '7');
      await tester.pump();
      expect(deletes, 1);
      expect(digits, ['7']);
    });

    testWidgets('désactivé : rien n\'est envoyé', (tester) async {
      final digits = <String>[];
      await tester.pumpWidget(harness(digits, () {}, enabled: false));

      await tester.enterText(find.byKey(const ValueKey('pin_input')), '5');
      expect(digits, isEmpty);
    });

    testWidgets('ne garde que des chiffres, 4 au maximum', (tester) async {
      final digits = <String>[];
      await tester.pumpWidget(harness(digits, () {}));

      await tester.enterText(find.byKey(const ValueKey('pin_input')), '1a2345');
      await tester.pump();
      expect(digits, ['1', '2', '3', '4']);
    });
  });

  testWidgets('PinDots remplit autant de pastilles que de chiffres', (
    tester,
  ) async {
    await tester.pumpWidget(app(const Scaffold(body: PinDots(filled: 2))));

    Color? colorOf(int i) =>
        ((tester.widget<Container>(
                  find.byKey(ValueKey('pin_dot_$i')),
                )).decoration!
                as BoxDecoration)
            .color;

    expect(colorOf(0), isNot(Colors.transparent));
    expect(colorOf(1), isNot(Colors.transparent));
    expect(colorOf(2), Colors.transparent);
    expect(colorOf(3), Colors.transparent);
  });

  group('RegisterView', () {
    testWidgets('l\'app en français ne plante pas sur un champ de saisie', (
      tester,
    ) async {
      await tester.pumpWidget(app(const RegisterView()));
      await tester.tap(find.byKey(const ValueKey('register_name')));
      await tester.pump();
      await tester.enterText(
        find.byKey(const ValueKey('register_name')),
        'Kofi',
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      final context = tester.element(find.byType(RegisterView));
      expect(MaterialLocalizations.of(context).okButtonLabel, 'OK');
      expect(Localizations.localeOf(context), appLocale);
    });

    testWidgets('l\'app en français ne plante pas sur un champ de saisie', (
      tester,
    ) async {
      await tester.pumpWidget(app(const RegisterView()));
      await tester.tap(find.byKey(const ValueKey('register_name')));
      await tester.pump();
      await tester.enterText(
        find.byKey(const ValueKey('register_name')),
        'Kofi',
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      final context = tester.element(find.byType(RegisterView));
      expect(MaterialLocalizations.of(context).okButtonLabel, 'OK');
      expect(Localizations.localeOf(context), appLocale);
    });

    testWidgets('Continuer reste grisé tant que le formulaire est incomplet', (
      tester,
    ) async {
      await tester.pumpWidget(app(const RegisterView()));

      FilledButton button() => tester.widget<FilledButton>(
        find.byKey(const ValueKey('register_continue')),
      );
      expect(find.text('Créer mon compte'), findsOneWidget);
      expect(button().onPressed, isNull);

      await tester.enterText(
        find.byKey(const ValueKey('register_name')),
        'Kofi Mensah',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register_phone')),
        '90123456',
      );
      await tester.pump();

      expect(button().onPressed, isNotNull);
      // Le numéro s'affiche groupé par deux.
      expect(phoneText(tester), '90 12 34 56');
    });

    testWidgets('le drapeau et +228 sont visibles sans toucher au champ', (
      tester,
    ) async {
      await tester.pumpWidget(app(const RegisterView()));

      expect(find.text('🇹🇬 +228'), findsOneWidget);
    });

    testWidgets('limite le numéro à 8 chiffres', (tester) async {
      await tester.pumpWidget(app(const RegisterView()));

      await tester.enterText(
        find.byKey(const ValueKey('register_phone')),
        '9012345678999',
      );
      await tester.pump();

      expect(phoneText(tester), '90 12 34 56');
    });
  });

  group('PinIncorrectView', () {
    testWidgets('indique les essais restants', (tester) async {
      await tester.pumpWidget(app(const PinIncorrectView(attemptsLeft: 2)));
      expect(find.text('PIN incorrect'), findsOneWidget);
      expect(find.text('Il vous reste 2 essais.'), findsOneWidget);
    });

    testWidgets('accorde au singulier', (tester) async {
      await tester.pumpWidget(app(const PinIncorrectView(attemptsLeft: 1)));
      expect(find.text('Il vous reste 1 essai.'), findsOneWidget);
    });
  });

  group('AccountLockedView', () {
    test('formatCountdown', () {
      expect(
        formatCountdown(const Duration(minutes: 14, seconds: 32)),
        '14:32',
      );
      expect(formatCountdown(const Duration(seconds: 5)), '00:05');
      expect(formatCountdown(const Duration(seconds: -3)), '00:00');
    });

    testWidgets('affiche le compte à rebours puis la fin du blocage', (
      tester,
    ) async {
      var now = DateTime.utc(2026, 1, 1, 12);
      final until = now.add(const Duration(minutes: 1, seconds: 3));
      await tester.pumpWidget(
        app(
          AccountLockedView(
            lockedUntilMs: until.millisecondsSinceEpoch,
            now: () => now,
          ),
        ),
      );

      expect(find.text('01:03'), findsOneWidget);

      now = now.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('01:00'), findsOneWidget);

      now = until;
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const ValueKey('countdown')), findsNothing);
      expect(find.text('Vous pouvez réessayer maintenant.'), findsOneWidget);
    });
  });

  testWidgets('AccountBlockedView explique le blocage', (tester) async {
    await tester.pumpWidget(app(const AccountBlockedView()));
    expect(find.text('Compte bloqué'), findsOneWidget);
    expect(
      find.text('Vous ne pouvez plus vous connecter ni payer.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('contact')), findsOneWidget);
  });
}

void loginViewTests() {
  group('LoginView en deux étapes', () {
    setUp(() async {
      await sl.reset();
      sl.registerSingleton<AuthRepository>(FakeAuthRepository());
    });
    tearDown(sl.reset);

    testWidgets('étape 1 : le bouton ne s\'active qu\'avec 8 chiffres', (
      tester,
    ) async {
      await tester.pumpWidget(app(const LoginView()));

      FilledButton button() => tester.widget<FilledButton>(
        find.byKey(const ValueKey('login_continue')),
      );
      expect(find.text('Se connecter'), findsOneWidget);
      expect(button().onPressed, isNull);
      expect(find.byKey(const ValueKey('pin_input')), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey('login_phone')),
        '90 12 34',
      );
      await tester.pump();
      expect(button().onPressed, isNull);

      await tester.enterText(
        find.byKey(const ValueKey('login_phone')),
        '90123456',
      );
      await tester.pump();
      expect(button().onPressed, isNotNull);
    });

    testWidgets('étape 2 : clavier PIN, « PIN oublié ? » et aucun bouton', (
      tester,
    ) async {
      await tester.pumpWidget(app(const LoginView()));
      await tester.enterText(
        find.byKey(const ValueKey('login_phone')),
        '90123456',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('login_continue')));
      await tester.pumpAndSettle();

      expect(find.text('Votre code PIN'), findsOneWidget);
      expect(find.byKey(const ValueKey('pin_input')), findsOneWidget);
      expect(find.byKey(const ValueKey('login_forgot_pin')), findsOneWidget);
      expect(find.text('+228 90 12 34 56'), findsOneWidget);
      expect(find.byKey(const ValueKey('login_continue')), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('numéro sans compte : message et bouton « Créer mon compte »', (
      tester,
    ) async {
      final repository = FakeAuthRepository()
        ..phoneExistsResponse = const Right(false);
      await sl.reset();
      sl.registerSingleton<AuthRepository>(repository);

      await tester.pumpWidget(app(const LoginView()));
      await tester.enterText(
        find.byKey(const ValueKey('login_phone')),
        '91111111',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('login_continue')));
      await tester.pumpAndSettle();

      expect(find.text('Aucun compte 2W avec ce numéro.'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('login_create_account')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('pin_input')), findsNothing);
    });

    testWidgets('le numéro affiché permet de revenir à l\'étape 1', (
      tester,
    ) async {
      await tester.pumpWidget(app(const LoginView()));
      await tester.enterText(
        find.byKey(const ValueKey('login_phone')),
        '90123456',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('login_continue')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('login_change_phone')));
      await tester.pump();

      expect(find.byKey(const ValueKey('login_continue')), findsOneWidget);
      expect(find.byKey(const ValueKey('pin_input')), findsNothing);
    });
  });
}
