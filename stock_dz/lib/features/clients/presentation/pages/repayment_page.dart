import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/domain/money_parser.dart';
import '../../../../core/domain/payment_method.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../injection_container.dart';
import '../cubit/repayment_cubit.dart';

/// Artboard 9 · Versement. The amount is applied to the oldest invoices first.
class RepaymentPage extends StatelessWidget {
  const RepaymentPage({super.key, required this.clientId, required this.clientName});

  final String clientId;
  final String clientName;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<RepaymentCubit>(param1: clientId)..load(),
      child: _RepaymentView(clientName: clientName),
    );
  }
}

class _RepaymentView extends StatefulWidget {
  const _RepaymentView({required this.clientName});

  final String clientName;

  @override
  State<_RepaymentView> createState() => _RepaymentViewState();
}

class _RepaymentViewState extends State<_RepaymentView> {
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _setAmount(Money value) {
    _amount.text = moneyToInput(value);
    context.read<RepaymentCubit>().setAmount(value);
  }

  String _methodLabel(PaymentMethod method) => switch (method) {
        PaymentMethod.cash => 'Espèces',
        PaymentMethod.ccpBaridimob => 'CCP / BaridiMob',
        PaymentMethod.cheque => 'Chèque',
      };

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RepaymentCubit>();

    return BlocConsumer<RepaymentCubit, RepaymentState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status == RepaymentStatus.saved) {
          showMessage(context, 'Versement enregistré.');
          Navigator.of(context).pop(true);
        } else if (state.status == RepaymentStatus.failure) {
          showMessage(context, state.errorMessage ?? 'Erreur.');
        }
      },
      builder: (context, state) {
        final preview = cubit.preview;
        final owed = state.owed;
        final tooMuch = state.amount != null && state.amount! > owed;

        return Scaffold(
          appBar: AppBar(title: Text('Versement · ${widget.clientName}', style: const TextStyle(fontWeight: FontWeight.w800))),
          body: state.loading
              ? const LoadingView()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    AppCard(
                      color: AppColors.amberTint,
                      borderColor: AppColors.amberBorder,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Dette actuelle', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.amber)),
                          Text(formatMoney(owed), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.amber)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _amount,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Montant reçu',
                        suffixText: 'DA',
                        errorText: tooMuch ? 'Supérieur à la dette' : null,
                      ),
                      onChanged: (text) => cubit.setAmount(parseMoney(text)),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        ActionChip(label: const Text('Tout régler'), onPressed: owed.isPositive ? () => _setAmount(owed) : null),
                        ActionChip(
                          label: const Text('Moitié'),
                          onPressed: owed.isPositive ? () => _setAmount(Money.centimes(owed.centimes ~/ 2)) : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text('Mode de paiement', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final method in PaymentMethod.values)
                          ChoiceChip(
                            label: Text(_methodLabel(method)),
                            selected: state.method == method,
                            onSelected: (_) => cubit.setMethod(method),
                          ),
                      ],
                    ),
                    if (preview.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const Text('Répartition (factures les plus anciennes d\'abord)', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      for (final line in preview) ...[
                        AppCard(
                          child: Row(
                            children: [
                              Expanded(child: Text(line.invoiceNumber, style: const TextStyle(fontWeight: FontWeight.w700))),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('− ${formatMoney(line.applied)}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.green)),
                                  Text(
                                    line.remainingAfter.isZero ? 'Soldée' : 'Reste ${formatMoney(line.remainingAfter)}',
                                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Nouvelle dette', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
                      Text(formatMoney(state.newBalance), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: state.isAmountValid && state.status != RepaymentStatus.saving ? cubit.confirm : null,
                    child: const Text('Enregistrer le versement'),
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
