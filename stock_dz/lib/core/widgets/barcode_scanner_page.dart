import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Camera set-up shared by every scanner screen: back camera, common retail codes.
MobileScannerController createRetailScanner() => MobileScannerController(
      facing: CameraFacing.back,
      detectionSpeed: DetectionSpeed.noDuplicates,
      formats: const [
        BarcodeFormat.ean13,
        BarcodeFormat.ean8,
        BarcodeFormat.upcA,
        BarcodeFormat.upcE,
        BarcodeFormat.code128,
        BarcodeFormat.code39,
        BarcodeFormat.qrCode,
      ],
    );

/// Dialog to type a barcode when the camera cannot read it. Null if cancelled.
Future<String?> askBarcodeByHand(BuildContext context) async {
  final input = TextEditingController();
  final code = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Saisir le code-barres'),
      content: TextField(
        controller: input,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(hintText: '6130000000000'),
        onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Annuler')),
        FilledButton(onPressed: () => Navigator.of(context).pop(input.text.trim()), child: const Text('Valider')),
      ],
    ),
  );
  input.dispose();
  return (code == null || code.isEmpty) ? null : code;
}

/// Full-screen camera that returns the first barcode it reads
/// (`Navigator.pop(context, code)`).
///
/// Never a black screen: if the camera cannot start, the reason is shown and
/// the code can always be typed by hand.
/// Needs the camera permission: see the "Platform setup" section of the README.
class BarcodeScannerPage extends StatefulWidget {
  const BarcodeScannerPage({super.key});

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage> {
  final _controller = createRetailScanner();
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish(String code) {
    if (_handled) return;
    _handled = true;
    Navigator.of(context).pop(code);
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.isNotEmpty) {
        _finish(value);
        return;
      }
    }
  }

  Future<void> _typeCode() async {
    final code = await askBarcodeByHand(context);
    if (code != null) _finish(code);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scanner un code-barres'),
        actions: [
          IconButton(tooltip: 'Lampe', icon: const Icon(Icons.flashlight_on_outlined), onPressed: _controller.toggleTorch),
          IconButton(tooltip: 'Changer de caméra', icon: const Icon(Icons.cameraswitch_outlined), onPressed: _controller.switchCamera),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error, child) => ScannerErrorView(error: error, onType: _typeCode),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: SafeArea(
              child: FilledButton.icon(
                onPressed: _typeCode,
                icon: const Icon(Icons.keyboard_outlined),
                label: const Text('Saisir le code à la main'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ScannerErrorView extends StatelessWidget {
  const ScannerErrorView({required this.error, required this.onType});

  final MobileScannerException error;
  final VoidCallback onType;

  String get _message => switch (error.errorCode) {
        MobileScannerErrorCode.permissionDenied =>
          "L'accès à la caméra est refusé.\nAllez dans Réglages › Applications › Stock DZ › Autorisations et activez la caméra.",
        MobileScannerErrorCode.unsupported => "Cet appareil ne permet pas de scanner avec la caméra.",
        _ => "La caméra n'a pas pu démarrer.${error.errorDetails?.message == null ? '' : '\n${error.errorDetails!.message}'}",
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.no_photography_outlined, color: Colors.white, size: 48),
          const SizedBox(height: 16),
          Text(_message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 15)),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: onType,
            style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Saisir le code à la main'),
          ),
        ],
      ),
    );
  }
}
