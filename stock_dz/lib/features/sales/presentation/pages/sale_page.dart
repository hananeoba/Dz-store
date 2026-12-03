import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/domain/money_parser.dart';
import '../../../../core/domain/payment_method.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/quantity_stepper.dart';
import '../../../../injection_container.dart';
import '../../../clients/domain/entities/client.dart';
import '../../../clients/presentation/pages/new_client_page.dart';
import '../../../stock/domain/entities/product.dart';
import '../../../stock/presentation/widgets/product_picker_sheet.dart';
import '../../domain/entities/invoice.dart';
import '../cubit/sale_cubit.dart';
import '../cubit/sale_state.dart';
import 'invoice_page.dart';
import 'pos_scanner_page.dart';

/// Artboard 5 · Vente (Espèces / Crédit / Versement + nouveau client).
class SalePage extends StatelessWidget {
  const SalePage({super.key, this.initialClient, this.autoScan = false});

  /// Pre-selects a client (used from the client's page).
  final Client? initialClient;

  /// Opens the camera right away (used by the widget's "Scanner" button).
  final bool autoScan;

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
      child: _SaleView(autoScan: autoScan),
    );
  }
}

class _SaleView extends StatefulWidget {
  const _SaleView({required this.autoScan});

  final bool autoScan;

  @override
  State<_SaleView> createState() => _SaleViewState();
}

class _SaleViewState extends State<_SaleView> {
  final _paid = TextEditingController();
  final _oldDebtPaid = TextEditingController();
  final _search = TextEditingController();
  final _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.autoScan) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scan();
      });
    }
  }

  @override
  void dispose() {
    _paid.dispose();
    _oldDebtPaid.dispose();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// Opens the camera in "point of sale" mode: it stays open and every code
  /// read is added to the cart.
  Future<void> _scan() async {
    final cubit = context.read<SaleCubit>();
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => PosScannerPage(cubit: cubit)));
  }

  /// Products matching the search box (name or barcode), in stock only.
  List<Product> _matches(List<Product> products) {
    final text = _search.text.trim().toLowerCase();
    if (text.isEmpty) return const [];
    return products
        .where((p) => !p.isOutOfStock && (p.name.toLowerCase().contains(text) || p.barcode.toLowerCase().contains(text)))
        .take(6)
        .toList();
  }

  void _addFromSearch(SaleCubit cubit, Product product) {
    cubit.addProduct(product);
    setState(_search.clear);
    _searchFocus.requestFocus();
  }

  /// Enter key: this is also how a USB / Bluetooth barcode scanner "types" a
  /// code, so an exact barcode (or a single match) is added immediately.
  void _submitSearch(SaleCubit cubit) {
    final text = _search.text.trim();
    if (text.isEmpty) return;

    final byCode = cubit.addByBarcode(text);
    if (byCode.outcome != ScanOutcome.notFound) {
      if (!byCode.isOk) showMessage(context, byCode.message);
      setState(_search.clear);
      _searchFocus.requestFocus();
      return;
    }

    final found = _matches(cubit.state.products);
    if (found.length == 1) {
      _addFromSearch(cubit, found.first);
    } else {
      showMessage(context, found.isEmpty ? 'Aucun produit trouvé.' : 'Choisissez un produit dans la liste.');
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

  Future<void> _showInvoice(SaleCubit cubit, Invoice invoice, {Money oldDebtPaid = Money.zero, Money oldDebtLeft = Money.zero}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => InvoicePage(invoice: invoice, oldDebtPaid: oldDebtPaid, oldDebtLeft: oldDebtLeft)),
    );
    _paid.clear();
    _oldDebtPaid.clear();
    _search.clear();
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
            _showInvoice(cubit, state.invoice!, oldDebtPaid: state.oldDebtPaid, oldDebtLeft: state.oldDebtRemaining);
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
              FilledButton.icon(
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Scanner les produits'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: _scan,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _search,
                focusNode: _searchFocus,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Chercher un produit ou saisir un code',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(icon: const Icon(Icons.close), onPressed: () => setState(_search.clear)),
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submitSearch(cubit),
              ),
              for (final product in _matches(state.products)) ...[
                const SizedBox(height: 6),
                AppCard(
                  onTap: () => _addFromSearch(cubit, product),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.add_circle_outline, color: AppColors.green),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(product.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text('${formatMoney(product.salePriceHt)} HT · ${product.quantity} en stock',
                                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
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
                label: const Text('Parcourir tous les produits'),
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
              ...[
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<Client>(
                        value: state.clients.contains(state.client) ? state.client : null,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: state.requiresClient ? 'Client' : 'Client (facultatif)',
                          suffixIcon: (!state.requiresClient && state.client != null)
                              ? IconButton(tooltip: 'Client de passage', icon: const Icon(Icons.close), onPressed: cubit.clearClient)
                              : null,
                        ),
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
                  onChanged: (text) => cubit.setAmountPaid(parseMoney(text) ?? Money.zero),
                ),
              ],
              if (state.client != null && state.oldDebt.isPositive) ...[
                const SizedBox(height: 14),
                AppCard(
                  color: AppColors.amberTint,
                  borderColor: AppColors.amberBorder,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Ancien crédit', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.amber)),
                          Text(formatMoney(state.oldDebt), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.amber)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _oldDebtPaid,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: "Régler l'ancien crédit (facultatif)",
                          suffixText: 'DA',
                          errorText: state.oldDebtPaymentTooHigh ? "Dépasse l'ancien crédit" : null,
                        ),
                        onChanged: (text) => cubit.setOldDebtPayment(parseMoney(text)),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            _oldDebtPaid.text = moneyToInput(state.oldDebt);
                            cubit.setOldDebtPayment(state.oldDebt);
                          },
                          child: const Text('Tout régler'),
                        ),
                      ),
                      if (state.oldDebtPaid.isPositive && !state.oldDebtPaymentTooHigh)
                        Text('Reste de l\'ancien crédit : ${formatMoney(state.oldDebtRemaining)}',
                            style: const TextStyle(fontSize: 12, color: AppColors.amber)),
                    ],
                  ),
                ),
              ],
              if (state.balanceDue.isPositive) ...[
                const SizedBox(height: 14),
                DatePickerField(label: 'Date limite de paiement', value: state.dueDate, onChanged: cubit.setDueDate),
              ],
              if (state.totalReceived.isPositive) ...[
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
                  if (state.oldDebtPaid.isPositive) ...[
                    _TotalRow('Ancien crédit réglé', formatMoney(state.oldDebtPaid)),
                    _TotalRow('Total à encaisser', formatMoney(state.totalReceived), bold: true, color: AppColors.green),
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
