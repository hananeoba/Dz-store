import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/barcode_scanner_page.dart';
import '../../../../core/widgets/quantity_stepper.dart';
import '../cubit/sale_cubit.dart';
import '../cubit/sale_state.dart';

/// Point-of-sale scanner: the camera stays open and every code read goes
/// straight into the cart, so the cashier never has to open "Ajouter un
/// produit". The cart is shown under the camera and can be adjusted there.
class PosScannerPage extends StatefulWidget {
  const PosScannerPage({super.key, required this.cubit});

  final SaleCubit cubit;

  @override
  State<PosScannerPage> createState() => _PosScannerPageState();
}

class _PosScannerPageState extends State<PosScannerPage> {
  static const _sameCodePause = Duration(milliseconds: 1500);

  final _controller = createRetailScanner();
  String? _lastCode;
  DateTime _lastAt = DateTime.fromMillisecondsSinceEpoch(0);
  ScanResult? _feedback;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handle(String code) {
    if (!mounted) return;
    final now = DateTime.now();
    // The camera sees the same barcode many times a second: ignore repeats
    // for a moment so one scan adds one unit.
    if (code == _lastCode && now.difference(_lastAt) < _sameCodePause) return;
    _lastCode = code;
    _lastAt = now;

    final result = widget.cubit.addByBarcode(code);
    result.isOk ? HapticFeedback.mediumImpact() : HapticFeedback.heavyImpact();
    setState(() => _feedback = result);
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.isNotEmpty) {
        _handle(value);
        return;
      }
    }
  }

  Future<void> _typeCode() async {
    final code = await askBarcodeByHand(context);
    if (code != null) {
      // A typed code is always meant: skip the repeat filter.
      _lastCode = null;
      _handle(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scanner les produits'),
        actions: [
          IconButton(tooltip: 'Lampe', icon: const Icon(Icons.flashlight_on_outlined), onPressed: _controller.toggleTorch),
          IconButton(tooltip: 'Changer de caméra', icon: const Icon(Icons.cameraswitch_outlined), onPressed: _controller.switchCamera),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: Stack(
              children: [
                MobileScanner(
                  controller: _controller,
                  onDetect: _onDetect,
                  errorBuilder: (context, error, child) => ScannerErrorView(error: error, onType: _typeCode),
                ),
                if (_feedback != null)
                  Positioned(
                    left: 12,
                    right: 12,
                    top: 12,
                    child: Material(
                      color: _feedback!.isOk ? AppColors.green : AppColors.red,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            Icon(_feedback!.isOk ? Icons.check_circle_outline : Icons.error_outline, color: Colors.white),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _feedback!.message,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 5,
            child: ColoredBox(
              color: AppColors.background,
              child: BlocBuilder<SaleCubit, SaleState>(
                bloc: widget.cubit,
                builder: (context, state) {
                  return Column(
                    children: [
                      Expanded(
                        child: state.items.isEmpty
                            ? const EmptyView('Visez un code-barres : le produit est ajouté au panier.')
                            : ListView(
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                                children: [
                                  for (final item in state.items) ...[
                                    AppCard(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(item.product.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                                Text(formatMoney(item.totalHt + item.vatAmount),
                                                    style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                                              ],
                                            ),
                                          ),
                                          QuantityStepper(
                                            quantity: item.quantity,
                                            onIncrement: () => widget.cubit.increment(item.product.id),
                                            onDecrement: () => widget.cubit.decrement(item.product.id),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                ],
                              ),
                      ),
                      SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Total TTC', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
                                  Text(formatMoney(state.totalTtc), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: _typeCode,
                                      icon: const Icon(Icons.keyboard_outlined),
                                      label: const Text('Saisir'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 2,
                                    child: FilledButton(
                                      onPressed: () => Navigator.of(context).pop(),
                                      child: Text(state.items.isEmpty ? 'Fermer' : 'Terminer · ${state.items.length} article(s)'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
