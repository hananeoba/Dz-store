import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../injection_container.dart';
import '../../../sales/presentation/pages/sale_page.dart';
import '../../domain/entities/client_summary.dart';
import '../../domain/entities/ledger_entry.dart';
import '../cubit/client_detail_cubit.dart';
import 'repayment_page.dart';

/// Artboard 8 · Fiche client.
class ClientDetailPage extends StatelessWidget {
  const ClientDetailPage({super.key, required this.clientId});

  final String clientId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ClientDetailCubit>(param1: clientId)..load(),
      child: const _DetailView(),
    );
  }
}

class _DetailView extends StatelessWidget {
  const _DetailView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ClientDetailCubit>();

    return BlocBuilder<ClientDetailCubit, ClientDetailState>(
      builder: (context, state) {
        final summary = state.summary;
        if (state.loading || summary == null) {
          return Scaffold(
            appBar: AppBar(),
            body: state.loading ? const LoadingView() : EmptyView(state.error ?? 'Client introuvable.'),
          );
        }

        final client = summary.client;
        final owes = summary.balance.isPositive;
        final limit = client.creditLimit;

        return Scaffold(
          appBar: AppBar(
            title: Text(client.name, style: const TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              IconButton(
                tooltip: 'Appeler',
                icon: const Icon(Icons.call_outlined),
                onPressed: () => launchUrl(Uri(scheme: 'tel', path: client.phone)),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              AppCard(
                color: owes ? AppColors.amberTint : AppColors.greenTint,
                borderColor: owes ? AppColors.amberBorder : AppColors.border,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(owes ? 'Doit' : 'Sans dette',
                        style: TextStyle(fontWeight: FontWeight.w700, color: owes ? AppColors.amber : AppColors.greenDark)),
                    Text(formatMoney(summary.balance),
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: owes ? AppColors.amber : AppColors.green)),
                    if (owes && summary.nextDueDate != null)
                      Text(
                        summary.status == DebtStatus.overdue
                            ? 'En retard depuis le ${formatDate(summary.nextDueDate!)}'
                            : 'Prochaine échéance : ${formatDate(summary.nextDueDate!)}',
                        style: TextStyle(color: summary.status == DebtStatus.overdue ? AppColors.red : AppColors.amber, fontWeight: FontWeight.w600),
                      ),
                    if (limit != null) ...[
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: limit.centimes == 0 ? 1 : (summary.balance.centimes / limit.centimes).clamp(0.0, 1.0),
                        color: summary.isOverLimit ? AppColors.red : AppColors.green,
                        backgroundColor: Colors.white,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      const SizedBox(height: 4),
                      Text('Plafond : ${formatMoney(limit)}${summary.isOverLimit ? ' · dépassé' : ''}',
                          style: TextStyle(fontSize: 12, color: summary.isOverLimit ? AppColors.red : AppColors.muted)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.payments_outlined),
                      label: const Text('Versement'),
                      onPressed: owes
                          ? () async {
                              await Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => RepaymentPage(clientId: client.id, clientName: client.name),
                              ));
                              cubit.load();
                            }
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Nouvelle vente'),
                      onPressed: () async {
                        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SalePage(initialClient: client)));
                        cubit.load();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(client.phone, style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (client.address != null) Text(client.address!, style: const TextStyle(color: AppColors.muted)),
                    if (client.nif != null) Text('NIF : ${client.nif}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    if (client.rc != null) Text('RC : ${client.rc}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text('Historique', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              if (state.history.isEmpty)
                const AppCard(child: Text('Aucune opération.', style: TextStyle(color: AppColors.muted)))
              else
                for (final entry in state.history) ...[_HistoryRow(entry), const SizedBox(height: 8)],
            ],
          ),
        );
      },
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow(this.entry);

  final LedgerEntry entry;

  @override
  Widget build(BuildContext context) {
    final isSale = entry.kind == LedgerKind.sale;
    return AppCard(
      child: Row(
        children: [
          Icon(isSale ? Icons.receipt_long_outlined : Icons.south_west, color: isSale ? AppColors.ink : AppColors.green),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isSale ? 'Facture ${entry.reference}' : 'Versement', style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(formatDate(entry.date), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                isSale ? formatMoney(entry.amount) : '− ${formatMoney(entry.amount)}',
                style: TextStyle(fontWeight: FontWeight.w800, color: isSale ? AppColors.ink : AppColors.green),
              ),
              if (isSale)
                entry.remaining.isPositive
                    ? StatusBadge.amber('Reste ${formatMoney(entry.remaining)}')
                    : const StatusBadge.green('Payée'),
            ],
          ),
        ],
      ),
    );
  }
}
