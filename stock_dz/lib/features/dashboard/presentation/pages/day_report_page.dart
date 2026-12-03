import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../injection_container.dart';
import '../cubit/day_report_cubit.dart';

/// Opens from "Ventes du jour": the day's profit and how the money came in.
class DayReportPage extends StatelessWidget {
  const DayReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<DayReportCubit>()..load(),
      child: const _DayReportView(),
    );
  }
}

class _DayReportView extends StatelessWidget {
  const _DayReportView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DayReportCubit>();

    return Scaffold(
      appBar: AppBar(title: const Text('Ventes du jour', style: TextStyle(fontWeight: FontWeight.w800))),
      body: BlocBuilder<DayReportCubit, DayReportState>(
        builder: (context, state) {
          final report = state.report;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(
                  children: [
                    IconButton(tooltip: 'Jour précédent', icon: const Icon(Icons.chevron_left), onPressed: () => cubit.shift(-1)),
                    Expanded(
                      child: Text(
                        cubit.isToday ? "Aujourd'hui" : DateFormat('EEEE d MMMM y', 'fr').format(state.day),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Jour suivant',
                      icon: const Icon(Icons.chevron_right),
                      onPressed: cubit.isToday ? null : () => cubit.shift(1),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: report == null
                    ? (state.loading
                        ? const LoadingView()
                        : EmptyView(state.error ?? 'Aucune donnée.'))
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        children: [
                          AppCard(
                            color: AppColors.greenTint,
                            borderColor: AppColors.green,
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Bénéfice du jour', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.greenDark)),
                                const SizedBox(height: 4),
                                Text(
                                  formatMoney(report.profit),
                                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.greenDark),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  "Prix de vente HT − prix d'achat, sur tout ce qui a été vendu (crédits inclus).",
                                  style: TextStyle(fontSize: 12, color: AppColors.greenDark),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          AppCard(
                            child: Column(
                              children: [
                                _Line('Factures', '${report.invoiceCount}'),
                                _Line('Ventes (TTC)', formatMoney(report.salesTtc), bold: true),
                                _Line('Encaissé sur les ventes', formatMoney(report.receivedOnSales)),
                                _Line('Anciens crédits encaissés', formatMoney(report.debtsCollected)),
                                _Line('Recette du jour', formatMoney(report.cashIn), bold: true, color: AppColors.green),
                                _Line('Vendu à crédit', formatMoney(report.newCredit), color: AppColors.amber),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text('Bénéfice par produit', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          if (report.products.isEmpty)
                            const AppCard(child: Text('Aucune vente ce jour.', style: TextStyle(color: AppColors.muted)))
                          else
                            for (final item in report.products) ...[
                              AppCard(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                          Text('${item.quantity} vendu(s)', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      formatMoney(item.profit),
                                      style: TextStyle(fontWeight: FontWeight.w800, color: item.profit.isPositive ? AppColors.green : AppColors.red),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.bold = false, this.color = AppColors.ink});

  final String label;
  final String value;
  final bool bold;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
          Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}
