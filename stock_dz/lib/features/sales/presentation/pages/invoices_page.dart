import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../injection_container.dart';
import '../cubit/invoices_cubit.dart';
import 'invoice_page.dart';

/// "Factures" tab: recent invoices, paid or with a remaining balance.
class InvoicesPage extends StatelessWidget {
  const InvoicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<InvoicesCubit>()..load(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Factures', style: TextStyle(fontWeight: FontWeight.w800))),
        body: BlocBuilder<InvoicesCubit, InvoicesState>(
          builder: (context, state) {
            if (state.loading) return const LoadingView();
            if (state.error != null) return EmptyView(state.error!);
            if (state.invoices.isEmpty) return const EmptyView('Aucune facture pour le moment.');

            return RefreshIndicator(
              onRefresh: context.read<InvoicesCubit>().load,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: state.invoices.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final invoice = state.invoices[index];
                  return AppCard(
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => InvoicePage(invoice: invoice))),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(invoice.number, style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text('${invoice.customerName} · ${formatDate(invoice.issuedAt)}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(formatMoney(invoice.totalTtc), style: const TextStyle(fontWeight: FontWeight.w800)),
                            invoice.isFullyPaid
                                ? const StatusBadge.green('Payée')
                                : StatusBadge.amber('Reste ${formatMoney(invoice.balanceDue)}'),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
