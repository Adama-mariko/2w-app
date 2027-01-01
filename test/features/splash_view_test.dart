import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/theme/app_theme.dart';
import 'package:two_w/features/splash/view/splash_view.dart';

void main() {
  testWidgets('affiche le logo 2W centré sur fond blanc', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const SplashView()),
    );

    expect(find.text('2W'), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, Colors.white);
  });
}
