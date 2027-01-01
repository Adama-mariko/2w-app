import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/network/network_error.dart';
import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_settings.dart';
import '../models/merchant_code.dart';
import '../models/payment_draft.dart';
import '../repositories/pay_repository.dart';
import '../view_model/scan_view_model.dart';

/// Construit l'aperçu du scanner. Remplaçable dans les tests : il n'y a pas de caméra sur
/// l'ordinateur.
typedef ScannerBuilder =
    Widget Function(
      BuildContext context,
      ValueChanged<String> onCode,
      VoidCallback onDenied,
    );

/// Écrans 10 et 37 : scanner le QR code du marchand (ou message si la caméra est refusée).
class ScanView extends StatefulWidget {
  const ScanView({this.viewModel, this.scannerBuilder, super.key});

  final ScanViewModel? viewModel;
  final ScannerBuilder? scannerBuilder;

  @override
  State<ScanView> createState() => _ScanViewState();
}

class _ScanViewState extends State<ScanView> {
  late final ScanViewModel _viewModel;
  MobileScannerController? _controller;
  bool _denied = false;

  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.viewModel ?? ScanViewModel(repository: sl<PayRepository>());
    if (widget.scannerBuilder == null) {
      _controller = MobileScannerController(
        formats: const [BarcodeFormat.qrCode],
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
    }
    _viewModel.onEvent = _onEvent;
  }

  @override
  void dispose() {
    _controller?.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _onEvent(
    RessourceViewModelEventType type,
    NetworkError? failure,
  ) async {
    if (type == RessourceViewModelEventType.success) {
      final merchant = _viewModel.preview!;
      await Get.toNamed<void>(
        Routes.payAmount,
        arguments: PaymentDraft(merchant: merchant),
      );
      _viewModel.resume();
      return;
    }
    if (failure?.id == 'merchant_not_found') {
      // Le code lu ne correspond à aucun marchand validé : écran 34.
      await Get.toNamed<void>(
        Routes.payMerchantNotFound,
        arguments: merchantCodeFromQr(_lastCode) ?? _lastCode,
      );
      _viewModel.resume();
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(failure?.message ?? 'Une erreur est survenue.')),
      );
    // On laisse le temps de lire avant de relire le même QR code.
    await Future<void>.delayed(const Duration(seconds: 2));
    _viewModel.resume();
  }

  String _lastCode = '';

  void _onCode(String content) {
    _lastCode = content;
    _viewModel.handle(content);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.maxWidth * 0.68;
          final frame = Rect.fromCenter(
            center: Offset(
              constraints.maxWidth / 2,
              constraints.maxHeight * 0.42,
            ),
            width: side,
            height: side,
          );
          return Stack(
            fit: StackFit.expand,
            children: [
              if (!_denied)
                widget.scannerBuilder?.call(
                      context,
                      _onCode,
                      () => setState(() => _denied = true),
                    ) ??
                    MobileScanner(
                      controller: _controller,
                      onDetect: (capture) {
                        final value = capture.barcodes
                            .map((b) => b.rawValue)
                            .whereType<String>()
                            .firstOrNull;
                        if (value != null) _onCode(value);
                      },
                      errorBuilder: (context, error) {
                        if (error.errorCode ==
                            MobileScannerErrorCode.permissionDenied) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) setState(() => _denied = true);
                          });
                        }
                        return const SizedBox.shrink();
                      },
                    ),
              if (!_denied)
                CustomPaint(
                  painter: _ScanFramePainter(frame),
                  child: const SizedBox.expand(),
                ),
              if (_denied) const _CameraDenied(),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      IconButton(
                        key: const ValueKey('scan_close'),
                        tooltip: 'Fermer',
                        onPressed: Get.back<void>,
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                      const Expanded(
                        child: Text(
                          'Scanner pour payer',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (_controller != null && !_denied)
                        IconButton(
                          key: const ValueKey('scan_torch'),
                          tooltip: 'Lampe',
                          onPressed: () => _controller!.toggleTorch(),
                          icon: const Icon(
                            Icons.flash_on_rounded,
                            color: Colors.white,
                          ),
                        )
                      else
                        const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),
              if (!_denied)
                Positioned(
                  left: 24,
                  right: 24,
                  top: frame.bottom + 24,
                  child: const Text(
                    'Placez le QR code du marchand dans le cadre',
                    key: ValueKey('scan_instruction'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              if (_viewModel.isBusy)
                const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              Positioned(
                left: 24,
                right: 24,
                bottom: 24,
                child: SafeArea(
                  child: OutlinedButton.icon(
                    key: const ValueKey('scan_enter_id'),
                    onPressed: () => replace(Routes.payEnterId),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                    icon: const Icon(Icons.keyboard_alt_outlined),
                    label: const Text('Saisir l\'ID marchand'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Écran 37 : l'accès à la caméra est refusé, le client peut saisir l'ID à la place.
class _CameraDenied extends StatelessWidget {
  const _CameraDenied();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.no_photography_outlined,
              size: 56,
              color: Colors.white,
            ),
            const SizedBox(height: 16),
            const Text(
              'Accès à la caméra refusé',
              key: ValueKey('camera_denied'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '2W a besoin de la caméra pour scanner le QR code. '
              'Vous pouvez aussi saisir l\'ID du marchand.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, height: 1.4),
            ),
            const SizedBox(height: 20),
            TextButton(
              key: const ValueKey('open_settings'),
              onPressed: openAppSettings,
              child: const Text(
                'Autoriser la caméra dans les réglages',
                style: TextStyle(color: AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Voile sombre avec une ouverture carrée et quatre coins orange.
class _ScanFramePainter extends CustomPainter {
  const _ScanFramePainter(this.frame);

  final Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    final hole = Path()
      ..addRRect(RRect.fromRectAndRadius(frame, const Radius.circular(18)));
    final veil = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      hole,
    );
    canvas.drawPath(
      veil,
      Paint()..color = Colors.black.withValues(alpha: 0.55),
    );

    final line = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const arm = 30.0;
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
  bool shouldRepaint(covariant _ScanFramePainter old) => old.frame != frame;
}
