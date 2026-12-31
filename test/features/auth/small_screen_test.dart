import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/localization/app_localization.dart';
import 'package:two_w/core/network/network_injection_container.dart';
import 'package:two_w/core/theme/app_theme.dart';
import 'package:two_w/features/auth/repositories/auth_repository.dart';
import 'package:two_w/features/auth/view/login_view.dart';
import 'package:two_w/features/auth/view_model/pin_setup_view_model.dart';
import 'package:two_w/features/auth/widgets/pin_setup_body.dart';

import '../../support/fake_auth_repository.dart';

/// Écran du téléphone de test (480×854 px, densité 1,5) : le clavier PIN ne doit jamais
/// déborder ni être coupé.
void main() {
  Widget app(Widget child) => MaterialApp(
    theme: AppTheme.light,
    locale: appLocale,
    supportedLocales: appSupportedLocales,
    localizationsDelegates: appLocalizationsDelegates,
    home: child,
  );

  void smallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(480, 854);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);
  }

  testWidgets('création du PIN avec bandeau : aucun débordement', (
    tester,
  ) async {
    smallScreen(tester);
    final viewModel = PinSetupViewModel(submit: (_) async => const Right(unit));
    await tester.pumpWidget(
      app(
        Scaffold(
          appBar: AppBar(title: const Text('Nouveau PIN')),
          body: PinSetupBody(
            viewModel: viewModel,
            title: 'Choisissez votre PIN',
            subtitle: '4 chiffres, à garder secret.',
            banner: const Text(
              '🔐 Votre PIN a été réinitialisé. Choisissez-en un nouveau.',
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('pin_key_0')), findsOneWidget);
  });

  testWidgets('connexion avec le clavier système ouvert : aucun débordement', (
    tester,
  ) async {
    smallScreen(tester);
    await sl.reset();
    sl.registerSingleton<AuthRepository>(FakeAuthRepository());
    addTearDown(sl.reset);

    await tester.pumpWidget(app(const LoginView()));
    expect(tester.takeException(), isNull);

    // Étape 2 : le clavier PIN.
    await tester.enterText(
      find.byKey(const ValueKey('login_phone')),
      '90123456',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('login_continue')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pin_key_5')), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Clavier du téléphone ouvert : il mange environ 40 % de la hauteur.
    tester.view.viewInsets = const FakeViewPadding(bottom: 500);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('login_forgot_pin')), findsOneWidget);
  });
}
