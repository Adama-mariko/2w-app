import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'capture_guide.dart';

/// Une photo prise, avec le cadre visé et la taille de l'écran : de quoi la recadrer.
class CapturedShot {
  const CapturedShot({
    required this.bytes,
    required this.frame,
    required this.view,
  });

  final Uint8List bytes;
  final Rect frame;
  final Size view;
}

typedef CameraControllerFactory =
    Future<CameraController> Function(CameraLensDirection lens);

Future<CameraController> _defaultFactory(CameraLensDirection lens) async {
  final cameras = await availableCameras();
  final camera = cameras.firstWhere(
    (c) => c.lensDirection == lens,
    orElse: () => cameras.first,
  );
  final controller = CameraController(
    camera,
    ResolutionPreset.high,
    enableAudio: false,
    imageFormatGroup: ImageFormatGroup.jpeg,
  );
  await controller.initialize();
  return controller;
}

/// Caméra plein écran avec un cadre de visée au format de la pièce (ou un ovale pour le selfie).
/// Se ferme avec un [CapturedShot], ou `null` si l'utilisateur renonce.
class CameraCaptureView extends StatefulWidget {
  const CameraCaptureView({
    required this.guide,
    this.controllerFactory = _defaultFactory,
    super.key,
  });

  final CaptureGuide guide;

  /// Remplaçable dans les tests : il n'y a pas de caméra sur l'ordinateur.
  final CameraControllerFactory controllerFactory;

  @override
  State<CameraCaptureView> createState() => _CameraCaptureViewState();
}

enum _Problem { denied, unavailable }

class _CameraCaptureViewState extends State<CameraCaptureView> {
  CameraController? _controller;
  _Problem? _problem;
  bool _capturing = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      final lens = widget.guide.usesFrontCamera
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      final controller = await widget.controllerFactory(lens);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } on CameraException catch (error) {
      if (!mounted) return;
      setState(
        () => _problem = error.code.startsWith('CameraAccess')
            ? _Problem.denied
            : _Problem.unavailable,
      );
    } catch (_) {
      if (mounted) setState(() => _problem = _Problem.unavailable);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _shoot(Size view) async {
    final controller = _controller;
    if (controller == null || _capturing) return;
    setState(() => _capturing = true);
    try {
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      Navigator.of(context).pop(
        CapturedShot(
          bytes: bytes,
          frame: captureFrame(widget.guide, view),
          view: view,
        ),
      );
    } catch (_) {
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final view = constraints.biggest;
          return Stack(
            fit: StackFit.expand,
            children: [
              if (_controller != null) _Preview(controller: _controller!),
              if (_controller != null)
                CustomPaint(
                  key: const ValueKey('capture_guide'),
                  painter: _GuidePainter(
                    guide: widget.guide,
                    frame: captureFrame(widget.guide, view),
                  ),
                ),
              if (_problem != null)
                _ProblemMessage(problem: _problem!)
              else if (_controller == null)
                const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      IconButton(
                        key: const ValueKey('capture_close'),
                        tooltip: 'Fermer',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                      Expanded(
                        child: Text(
                          widget.guide.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),
              if (_controller != null) ...[
                Positioned(
                  left: 24,
                  right: 24,
                  top: captureFrame(widget.guide, view).bottom + 20,
                  child: Text(
                    widget.guide.instruction,
                    key: const ValueKey('capture_instruction'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 32,
                  child: SafeArea(
                    child: Center(
                      child: Semantics(
                        button: true,
                        label: 'Prendre la photo',
                        child: GestureDetector(
                          key: const ValueKey('capture_shutter'),
                          onTap: () => _shoot(view),
                          child: Container(
                            width: 76,
                            height: 76,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primary,
                                width: 4,
                              ),
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _capturing
                                    ? AppColors.textMuted
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// L'aperçu remplit l'écran (« cover »), comme le suppose le recadrage de la photo.
class _Preview extends StatelessWidget {
  const _Preview({required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final size = controller.value.previewSize;
    if (size == null) return const SizedBox.shrink();
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          // L'aperçu est donné en paysage ; l'app reste en portrait.
          width: size.height,
          height: size.width,
          child: CameraPreview(controller),
        ),
      ),
    );
  }
}

class _ProblemMessage extends StatelessWidget {
  const _ProblemMessage({required this.problem});

  final _Problem problem;

  @override
  Widget build(BuildContext context) {
    final denied = problem == _Problem.denied;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              denied ? Icons.no_photography_outlined : Icons.error_outline,
              size: 56,
              color: Colors.white,
            ),
            const SizedBox(height: 16),
            Text(
              denied ? 'Accès à la caméra refusé' : 'Caméra indisponible',
              key: const ValueKey('capture_problem'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              denied
                  ? '2W a besoin de la caméra pour photographier votre pièce. '
                        'Autorisez la caméra dans les réglages du téléphone, '
                        'puis réessayez.'
                  : 'Impossible d\'ouvrir la caméra pour le moment. Réessayez.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

/// Voile sombre avec une ouverture au format de la pièce (ou ovale), et quatre coins orange.
class _GuidePainter extends CustomPainter {
  const _GuidePainter({required this.guide, required this.frame});

  final CaptureGuide guide;
  final Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    final hole = guide.isDocument
        ? (Path()..addRRect(
            RRect.fromRectAndRadius(frame, const Radius.circular(14)),
          ))
        : (Path()..addOval(frame));
    final veil = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      hole,
    );
    canvas.drawPath(veil, Paint()..color = Colors.black.withValues(alpha: 0.6));

    final line = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    if (!guide.isDocument) {
      canvas.drawOval(frame, line);
      return;
    }
    const arm = 26.0;
    for (final (corner, dx, dy) in [
      (frame.topLeft, 1.0, 1.0),
      (frame.topRight, -1.0, 1.0),
      (frame.bottomLeft, 1.0, -1.0),
      (frame.bottomRight, -1.0, -1.0),
    ]) {
      canvas.drawLine(corner, corner.translate(arm * dx, 0), line);
      canvas.drawLine(corner, corner.translate(0, arm * dy), line);
    }
  }

  @override
  bool shouldRepaint(covariant _GuidePainter old) =>
      old.guide != guide || old.frame != frame;
}
