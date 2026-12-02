import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/money_parser.dart';
import '../../../../core/domain/payment_method.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/barcode_scanner_page.dart';
import '../../../../core/widgets/quantity_stepper.dart';
import '../../../../injection_container.dart';
import '../../../clients/domain/entities/client.dart';
import '../../../clients/presentation/pages/new_client_page.dart';
import '../../../stock/presentation/widgets/product_picker_sheet.dart';
import '../../domain/entities/invoice.dart';
import '../cubit/sale_cubit.dart';
import '../cubit/sale_state.dart';
import 'invoice_page.dart';

/// Artboard 5 · Vente (Espèces / Crédit / Versement + nouveau client).
class SalePage extends StatelessWidget {
  const SalePage({super.key, this.initialClient});

  /// Pre-selects a client (used from the client's page).
  final Client? initialClient;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final cubit = sl<SaleCubit>();
        cubit.load().then((_) {
          if (initialClient != null) {
            cubit.selectClient(initialClient!);
            cubit.selectMode(PaymentMode.credit);
          }
        });
        return cubit;
      },
      child: const _SaleView(),
    );
  }
}

class _SaleView extends StatefulWidget {
  const _SaleView();

  @override
  State<_SaleView> createState() => _SaleViewState();
}

class _SaleViewState extends State<_SaleView> {
  final _paid = TextEditingController();

  @override
  void dispose() {
    _paid.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final cubit = context.read<SaleCubit>();
    final code = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const BarcodeScannerPage()));
    if (!mounted || code == null) return;

    final matches = cubit.state.products.where((p) => p.barcode == code);
    if (matches.isEmpty) {
      showMessage(context, 'Aucun produit avec le code $code.');
    } else if (matches.first.isOutOfStock) {
      showMessage(context, '${matches.first.name} est épuisé.');
    } else {
      cubit.addProduct(matches.first);
    }
  }

  Future<void> _newClient() async {
    final cubit = context.read<SaleCubit>();
    final client = await Navigator.of(context).push<Client>(MaterialPageRoute(builder: (_) => const NewClientPage()));
    if (client != null) cubit.clientCreated(client);
  }

  Future<void> _askLimit(SaleCubit cubit, String message) async {
    final accept = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Plafond de crédit dépassé'),
        content: Text('$message\n\nContinuer quand même ?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Continuer')),
        ],
      ),
    );
    if (accept == true) {
      cubit.confirm(overrideLimit: true);
    } else {
      cubit.dismissWarning();
    }
  }

  Future<void> _showInvoice(SaleCubit cubit, Invoice invoice) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => InvoicePage(invoice: invoice)));
    _paid.clear();
    await cubit.reset();
  }

  String _methodLabel(PaymentMethod method) => switch (method) {
        PaymentMethod.cash => 'Espèces',
        PaymentMethod.ccpBaridimob => 'CCP / BaridiMob',
        PaymentMethod.cheque => 'Chèque',
      };

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SaleCubit>();

    return BlocConsumer<SaleCubit, SaleState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        switch (state.status) {
          case SaleStatus.success:
            _showInvoice(cubit, state.invoice!);
          case SaleStatus.limitExceeded:
            _askLimit(cubit, state.errorMessage ?? 'Ce client dépasse son plafond.');
          case SaleStatus.failure:
            showMessage(context, state.errorMessage ?? 'Erreur.');
          case SaleStatus.editing || SaleStatus.submitting:
            break;
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Nouvelle vente', style: TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              IconButton(tooltip: 'Scanner', icon: const Icon(Icons.qr_code_scanner), onPressed: _scan),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Panier', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  Text('${state.items.length} article(s)', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 8),
              for (final item in state.items) ...[
                AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.product.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text('${formatMoney(item.product.salePriceHt)} HT · TVA ${item.product.vatRate.percent} %',
                                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                          ],
                        ),
                      ),
                      QuantityStepper(
                        quantity: item.quantity,
                        onIncrement: () => cubit.increment(item.product.id),
                        onDecrement: () => cubit.decrement(item.product.id),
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
                  final product = await showProductPicker(context, state.products, hideOutOfStock: true);
                  if (product != null) cubit.addProduct(product);
                },
              ),
              const SizedBox(height: 22),
              const Text('Paiement', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SegmentedButton<PaymentMode>(
                segments: const [
                  ButtonSegment(value: PaymentMode.cash, label: Text('Espèces')),
                  ButtonSegment(value: PaymentMode.credit, label: Text('Crédit')),
                  ButtonSegment(value: PaymentMode.installment, label: Text('Versement')),
                ],
                selected: {state.paymentMode},
                showSelectedIcon: false,
                onSelectionChanged: (selection) => cubit.selectMode(selection.first),
              ),
              const SizedBox(height: 6),
              Text(
                switch (state.paymentMode) {
                  PaymentMode.cash => 'Le client paie tout maintenant.',
                  PaymentMode.credit => 'Rien n\'est payé : le total devient une dette.',
                  PaymentMode.installment => 'Une partie est payée maintenant, le reste devient une dette.',
                },
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              if (state.requiresClient) ...[
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<Client>(
                        value: state.clients.contains(state.client) ? state.client : null,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Client'),
                        items: [for (final c in state.clients) DropdownMenuItem(value: c, child: Text(c.name, overflow: TextOverflow.ellipsis))],
                        onChanged: (client) {
                          if (client != null) cubit.selectClient(client);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: TextButton.icon(
                        icon: const Icon(Icons.person_add_alt_1_outlined),
                        label: const Text('Nouveau'),
                        onPressed: _newClient,
                      ),
                    ),
                  ],
                ),
              ],
              if (state.paymentMode == PaymentMode.installment) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _paid,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Montant payé maintenant', suffixText: 'DA'),
                  onChanged: (text) {
                    final value = parseMoney(text);
                    if (value != null) cubit.setAmountPaid(value);
                  },
                ),
              ],
              if (state.balanceDue.isPositive) ...[
                const SizedBox(height: 14),
                DatePickerField(label: 'Date limite de paiement', value: state.dueDate, onChanged: cubit.setDueDate),
              ],
              if (state.paidNow.isPositive) ...[
                const SizedBox(height: 14),
                const Text('Reçu en', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final method in PaymentMethod.values)
                      ChoiceChip(
                        label: Text(_methodLabel(method)),
                        selected: state.paymentMethod == method,
                        onSelected: (_) => cubit.selectMethod(method),
                      ),
                  ],
                ),
              ],
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.border))),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TotalRow('Total HT', formatMoney(state.subtotalHt)),
                  _TotalRow('TVA', formatMoney(state.totalVat)),
                  _TotalRow('Total TTC', formatMoney(state.totalTtc), bold: true),
                  if (state.paymentMode != PaymentMode.cash) ...[
                    _TotalRow('Payé maintenant', formatMoney(state.paidNow)),
                    _TotalRow('Reste à payer (dette)', formatMoney(state.balanceDue), color: AppColors.amber, bold: true),
                  ],
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: state.canSubmit ? () => cubit.confirm() : null,
                    child: state.status == SaleStatus.submitting
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                        : const Text('Valider · générer la facture'),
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

class _TotalRow extends StatelessWidget {
  const _TotalRow(this.label, this.value, {this.bold = false, this.color = AppColors.ink});

  final String label;
  final String value;
  final bool bold;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
          Text(value, style: TextStyle(fontSize: bold ? 18 : 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}
