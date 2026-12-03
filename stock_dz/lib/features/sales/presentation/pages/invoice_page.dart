import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../injection_container.dart';
import '../../../shop/presentation/cubit/shop_profile_cubit.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/services/amount_in_words.dart';
import '../../domain/services/invoice_document_generator.dart';

/// Artboard 6 · Facture. Shows the invoice and shares / prints the PDF.
class InvoicePage extends StatelessWidget {
  const InvoicePage({
    super.key,
    required this.invoice,
    this.oldDebtPaid = Money.zero,
    this.oldDebtLeft = Money.zero,
  });

  final Invoice invoice;

  /// Old debt paid at the same time as this sale (shown here only; the invoice
  /// itself stays about this sale).
  final Money oldDebtPaid;
  final Money oldDebtLeft;

  Future<void> _share(BuildContext context) async {
    try {
      final bytes = await sl<InvoiceDocumentGenerator>().generate(invoice, context.read<ShopProfileCubit>().state.profile!);
      await Printing.sharePdf(bytes: bytes, filename: '${invoice.number}.pdf');
    } on Object {
      if (context.mounted) showMessage(context, 'Impossible de générer le PDF.');
    }
  }

  Future<void> _print(BuildContext context) async {
    try {
      final bytes = await sl<InvoiceDocumentGenerator>().generate(invoice, context.read<ShopProfileCubit>().state.profile!);
      await Printing.layoutPdf(name: invoice.number, onLayout: (_) async => bytes);
    } on Object {
      if (context.mounted) showMessage(context, 'Impossible d\'imprimer.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = sl<AmountInWords>().convert(invoice.totalTtc);
    final paid = invoice.isFullyPaid;
    final shop = context.read<ShopProfileCubit>().state.profile!;

    return Scaffold(
      appBar: AppBar(title: Text('Facture ${invoice.number}', style: const TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (oldDebtPaid.isPositive) ...[
            AppCard(
              color: AppColors.greenTint,
              borderColor: AppColors.green,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ancien crédit réglé : ${formatMoney(oldDebtPaid)}',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.greenDark)),
                  Text(
                    oldDebtLeft.isPositive ? 'Il reste ${formatMoney(oldDebtLeft)} à payer sur les anciens crédits.' : "Le client n'a plus d'ancien crédit.",
                    style: const TextStyle(fontSize: 12, color: AppColors.greenDark),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(shop.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                    paid ? const StatusBadge.green('Payée') : const StatusBadge.amber('Reste à payer'),
                  ],
                ),
                Text(shop.address, style: const TextStyle(color: AppColors.muted)),
                Text('Tél : ${shop.phone}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                if (shop.legalLine.isNotEmpty) Text(shop.legalLine, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                const Divider(height: 28),
                Text('Date : ${formatDate(invoice.issuedAt)}'),
                Text('Client : ${invoice.customerName}', style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                for (final line in invoice.lines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(line.productName, style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text('${line.quantity} × ${formatMoney(line.unitPriceHt)} · TVA ${line.vatRate.percent} %',
                                  style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                            ],
                          ),
                        ),
                        Text(formatMoney(line.totalTtc), style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                const Divider(height: 28),
                _Row('Total HT', formatMoney(invoice.subtotalHt)),
                _Row('TVA', formatMoney(invoice.totalVat)),
                _Row('Total TTC', formatMoney(invoice.totalTtc), bold: true),
                if (!paid) ...[
                  _Row('Payé', formatMoney(invoice.amountPaid)),
                  _Row('Reste à payer', formatMoney(invoice.balanceDue), bold: true, color: AppColors.amber),
                  if (invoice.dueDate != null) _Row('Échéance', formatDate(invoice.dueDate!)),
                ],
                const SizedBox(height: 12),
                Text('Arrêtée la présente facture à la somme de : $words', style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(icon: const Icon(Icons.print_outlined), label: const Text('Imprimer'), onPressed: () => _print(context)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(icon: const Icon(Icons.ios_share), label: const Text('Partager PDF'), onPressed: () => _share(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.bold = false, this.color = AppColors.ink});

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
