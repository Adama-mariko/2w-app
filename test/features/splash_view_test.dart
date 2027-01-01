import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/theme/app_theme.dart';
import 'package:two_w/features/splash/view/splash_view.dart';

void main() {
  testWidgets('affiche le logo 2W sur fond sombre', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const SplashView()),
    );

    expect(find.text('2W'), findsNWidgets(2));
    expect(find.text('Payez et encaissez par QR code'), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, const Color(0xFF0B0B0B));
  });
}
