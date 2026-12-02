import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/money_parser.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/barcode_scanner_page.dart';
import '../../../../injection_container.dart';
import '../../domain/entities/product.dart';
import '../cubit/add_product_cubit.dart';

const productCategories = ['Épicerie', 'Boissons', 'Produits laitiers', 'Hygiène', 'Autre'];

/// Artboard 3 · Nouveau produit. Pops with `true` when a product was saved.
class AddProductPage extends StatelessWidget {
  const AddProductPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<AddProductCubit>(),
      child: const _AddProductView(),
    );
  }
}

class _AddProductView extends StatefulWidget {
  const _AddProductView();

  @override
  State<_AddProductView> createState() => _AddProductViewState();
}

class _AddProductViewState extends State<_AddProductView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _barcode = TextEditingController();
  final _purchasePrice = TextEditingController();
  final _salePrice = TextEditingController();
  final _quantity = TextEditingController(text: '0');
  final _threshold = TextEditingController(text: '5');
  String _category = productCategories.first;
  VatRate _vat = VatRate.standard;

  @override
  void dispose() {
    _name.dispose();
    _barcode.dispose();
    _purchasePrice.dispose();
    _salePrice.dispose();
    _quantity.dispose();
    _threshold.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScannerPage()),
    );
    if (!mounted || code == null) return;
    _barcode.text = code;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    context.read<AddProductCubit>().submit(
          name: _name.text,
          barcode: _barcode.text,
          category: _category,
          purchasePrice: parseMoney(_purchasePrice.text)!,
          salePriceHt: parseMoney(_salePrice.text)!,
          quantity: int.parse(_quantity.text.trim()),
          lowStockThreshold: int.parse(_threshold.text.trim()),
          vatRate: _vat,
        );
  }

  String? _requiredText(String? value) => (value ?? '').trim().isEmpty ? 'Obligatoire' : null;

  String? _wholeNumber(String? value) {
    final number = int.tryParse((value ?? '').trim());
    if (number == null || number < 0) return 'Nombre entier ≥ 0';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AddProductCubit, AddProductState>(
      listener: (context, state) {
        if (state.status == AddProductStatus.saved) {
          showMessage(context, 'Produit enregistré.');
          Navigator.of(context).pop(true);
        } else if (state.status == AddProductStatus.failure) {
          showMessage(context, state.errorMessage ?? 'Erreur.');
        }
      },
      builder: (context, state) {
        final saving = state.status == AddProductStatus.saving;

        return Scaffold(
          appBar: AppBar(title: const Text('Nouveau produit', style: TextStyle(fontWeight: FontWeight.w800))),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Nom du produit'),
                  validator: _requiredText,
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _barcode,
                        decoration: const InputDecoration(labelText: 'Code-barres / Référence'),
                        validator: _requiredText,
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.filledTonal(
                      tooltip: 'Scanner un code-barres',
                      onPressed: _scan,
                      icon: const Icon(Icons.qr_code_scanner),
                      constraints: const BoxConstraints.tightFor(width: 56, height: 56),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: const InputDecoration(labelText: 'Catégorie'),
                  items: [for (final c in productCategories) DropdownMenuItem(value: c, child: Text(c))],
                  onChanged: (value) => setState(() => _category = value ?? _category),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: MoneyFormField(controller: _purchasePrice, label: "Prix d'achat")),
                    const SizedBox(width: 10),
                    Expanded(child: MoneyFormField(controller: _salePrice, label: 'Prix de vente HT')),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _quantity,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Quantité initiale'),
                        validator: _wholeNumber,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _threshold,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: "Seuil d'alerte"),
                        validator: _wholeNumber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text('TVA', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                SegmentedButton<VatRate>(
                  segments: const [
                    ButtonSegment(value: VatRate.standard, label: Text('19 %')),
                    ButtonSegment(value: VatRate.reduced, label: Text('9 %')),
                    ButtonSegment(value: VatRate.exempt, label: Text('Exonéré')),
                  ],
                  selected: {_vat},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) => setState(() => _vat = selection.first),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: saving ? null : _submit,
                  child: saving
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : const Text('Enregistrer le produit'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
