import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/domain/money_parser.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/quantity_stepper.dart';
import '../../../../injection_container.dart';
import '../../../stock/presentation/widgets/product_picker_sheet.dart';
import '../cubit/purchase_cubit.dart';

/// Artboard 4 · Achat. Goods received from a supplier: confirming adds to the stock.
class PurchasePage extends StatelessWidget {
  const PurchasePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PurchaseCubit>()..load(),
      child: const _PurchaseView(),
    );
  }
}

class _PurchaseView extends StatelessWidget {
  const _PurchaseView();

  Future<void> _editCost(BuildContext context, PurchaseCartLine line) async {
    final cubit = context.read<PurchaseCubit>();
    final controller = TextEditingController(text: moneyToInput(line.unitCost));

    final cost = await showDialog<Money>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text("Prix d'achat · ${line.product.name}"),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(suffixText: 'DA'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Annuler')),
          TextButton(
            onPressed: () {
              final value = parseMoney(controller.text);
              if (value != null) Navigator.of(dialogContext).pop(value);
            },
            child: const Text('Valider'),
          ),
        ],
      ),
    );

    if (cost != null) cubit.setUnitCost(line.product.id, cost);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PurchaseCubit>();

    return BlocConsumer<PurchaseCubit, PurchaseState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == PurchaseStatus.saved) {
          showMessage(context, 'Achat enregistré, stock mis à jour.');
          Navigator.of(context).pop(true);
        } else if (state.status == PurchaseStatus.failure) {
          showMessage(context, state.errorMessage ?? 'Erreur.');
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('Nouvel achat', style: TextStyle(fontWeight: FontWeight.w800))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              TextField(
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Fournisseur', hintText: PurchaseCubit.defaultSupplier),
                onChanged: cubit.setSupplier,
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Produits reçus', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  Text('${state.lines.length} ligne(s)', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 8),
              for (final line in state.lines) ...[
                AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(line.product.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            InkWell(
                              onTap: () => _editCost(context, line),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      "${formatMoney(line.unitCost)} l'unité",
                                      style: const TextStyle(fontSize: 12, color: AppColors.green, fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.edit_outlined, size: 14, color: AppColors.green),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      QuantityStepper(
                        quantity: line.quantity,
                        onIncrement: () => cubit.increment(line.product.id),
                        onDecrement: () => cubit.decrement(line.product.id),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un produit'),
                onPressed: () async {
                  final product = await showProductPicker(context, state.products);
                  if (product != null) cubit.addProduct(product);
                },
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.border))),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Total de l'achat (HT)", style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
                      Text(formatMoney(state.totalHt), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: state.canSubmit ? cubit.confirm : null,
                    child: const Text('Valider · ajouter au stock'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
