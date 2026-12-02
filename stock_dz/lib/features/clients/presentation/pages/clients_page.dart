import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../injection_container.dart';
import '../../domain/entities/client_summary.dart';
import '../cubit/clients_cubit.dart';
import 'client_detail_page.dart';
import 'new_client_page.dart';

/// Artboard 7 · Clients (who owes, who is debt free).
class ClientsPage extends StatelessWidget {
  const ClientsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => sl<ClientsCubit>()..load(), child: const _ClientsView());
  }
}

class _ClientsView extends StatelessWidget {
  const _ClientsView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ClientsCubit>();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nouveau client',
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        onPressed: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NewClientPage()));
          cubit.load();
        },
        child: const Icon(Icons.person_add_alt_1_outlined),
      ),
      body: BlocBuilder<ClientsCubit, ClientsState>(
        builder: (context, state) {
          return Column(
            children: [
              GreenHeader(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Clients', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    const Text('Total à recouvrer', style: TextStyle(fontSize: 13)),
                    Text(formatMoney(state.totalDebt), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                    Text('${state.debtorsCount} débiteur(s) · ${state.overdueCount} en retard', style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  decoration: const InputDecoration(hintText: 'Rechercher un client ou un téléphone', prefixIcon: Icon(Icons.search)),
                  onChanged: cubit.search,
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _Chip('Tous', DebtFilter.all, state.filter, cubit.setFilter),
                    _Chip('Avec dette', DebtFilter.withDebt, state.filter, cubit.setFilter),
                    _Chip('En retard', DebtFilter.overdue, state.filter, cubit.setFilter),
                    _Chip('Sans dette', DebtFilter.clear, state.filter, cubit.setFilter),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(child: _List(state)),
            ],
          );
        },
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.value, this.selected, this.onSelected);

  final String label;
  final DebtFilter value;
  final DebtFilter selected;
  final ValueChanged<DebtFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final isSelected = value == selected;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        showCheckmark: false,
        selectedColor: AppColors.green,
        backgroundColor: AppColors.surface,
        labelStyle: TextStyle(fontWeight: FontWeight.w700, color: isSelected ? Colors.white : AppColors.ink),
        shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
        onSelected: (_) => onSelected(value),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List(this.state);

  final ClientsState state;

  @override
  Widget build(BuildContext context) {
    if (state.loading) return const LoadingView();
    if (state.error != null) return EmptyView(state.error!);

    final items = state.visible;
    if (items.isEmpty) {
      return EmptyView(state.summaries.isEmpty
          ? 'Aucun client pour le moment.\nAppuyez sur le bouton pour en ajouter un.'
          : 'Aucun client ne correspond.');
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) => _ClientRow(items[index]),
    );
  }
}

class _ClientRow extends StatelessWidget {
  const _ClientRow(this.summary);

  final ClientSummary summary;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ClientsCubit>();
    final client = summary.client;

    final (Widget badge, Color amountColor) = switch (summary.status) {
      DebtStatus.clear => (const StatusBadge.green('Sans dette'), AppColors.green),
      DebtStatus.owing => (const StatusBadge.amber('Doit'), AppColors.amber),
      DebtStatus.overdue => (const StatusBadge.red('En retard'), AppColors.red),
    };

    return AppCard(
      onTap: () async {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ClientDetailPage(clientId: client.id)));
        cubit.load();
      },
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.greenTint,
            foregroundColor: AppColors.greenDark,
            child: Text(client.name.isEmpty ? '?' : client.name.characters.first.toUpperCase()),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(client.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  summary.nextDueDate != null && summary.status != DebtStatus.clear
                      ? 'Échéance ${formatDate(summary.nextDueDate!)}'
                      : client.phone,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (summary.status != DebtStatus.clear)
                Text(formatMoney(summary.balance), style: TextStyle(fontWeight: FontWeight.w800, color: amountColor)),
              const SizedBox(height: 4),
              badge,
            ],
          ),
        ],
      ),
    );
  }
}
