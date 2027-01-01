import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/camera/camera_capture_view.dart';
import 'package:two_w/core/camera/capture_guide.dart';
import 'package:two_w/core/localization/app_localization.dart';
import 'package:two_w/core/theme/app_theme.dart';

void main() {
  Future<void> show(
    WidgetTester tester,
    CaptureGuide guide,
    CameraControllerFactory factory,
  ) async {
    tester.view.physicalSize = const Size(480, 854);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: appLocale,
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: CameraCaptureView(
          key: ValueKey(guide),
          guide: guide,
          controllerFactory: factory,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('caméra refusée : message clair, on peut fermer', (tester) async {
    await show(
      tester,
      CaptureGuide.idFront,
      (_) async => throw CameraException('CameraAccessDenied', 'refusé'),
    );

    expect(find.text('Accès à la caméra refusé'), findsOneWidget);
    expect(find.byKey(const ValueKey('capture_close')), findsOneWidget);
    expect(find.byKey(const ValueKey('capture_shutter')), findsNothing);
  });

  testWidgets('caméra en panne : message « indisponible »', (tester) async {
    await show(
      tester,
      CaptureGuide.selfie,
      (_) async => throw CameraException('cameraNotReadable', 'panne'),
    );

    expect(find.text('Caméra indisponible'), findsOneWidget);
  });

  testWidgets(
    'demande la bonne caméra : arrière pour la CNI, avant pour le selfie',
    (tester) async {
      final lenses = <CameraLensDirection>[];
      Future<CameraController> factory(CameraLensDirection lens) async {
        lenses.add(lens);
        throw CameraException('cameraNotReadable', 'test');
      }

      await show(tester, CaptureGuide.idBack, factory);
      await show(tester, CaptureGuide.selfie, factory);

      expect(lenses, [CameraLensDirection.back, CameraLensDirection.front]);
    },
  );

  testWidgets('le titre de la pièce est affiché', (tester) async {
    await show(
      tester,
      CaptureGuide.idBack,
      (_) async => throw CameraException('x', 'x'),
    );

    expect(find.text('CNI · verso'), findsOneWidget);
  });
}
