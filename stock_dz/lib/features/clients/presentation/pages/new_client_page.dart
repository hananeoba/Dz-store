import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/money_parser.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../injection_container.dart';
import '../cubit/add_client_cubit.dart';

/// Artboard 10 · Nouveau client. Pops with the created `Client`.
/// Only name and phone are required.
class NewClientPage extends StatelessWidget {
  const NewClientPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => sl<AddClientCubit>(), child: const _NewClientView());
  }
}

class _NewClientView extends StatefulWidget {
  const _NewClientView();

  @override
  State<_NewClientView> createState() => _NewClientViewState();
}

class _NewClientViewState extends State<_NewClientView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _nif = TextEditingController();
  final _rc = TextEditingController();
  final _limit = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _phone, _address, _nif, _rc, _limit]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v) => (v ?? '').trim().isEmpty ? 'Obligatoire' : null;

  String? _optional(String text) => text.trim().isEmpty ? null : text.trim();

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AddClientCubit>().submit(
          name: _name.text,
          phone: _phone.text,
          address: _optional(_address.text),
          nif: _optional(_nif.text),
          rc: _optional(_rc.text),
          creditLimit: parseMoney(_limit.text),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AddClientCubit, AddClientState>(
      listener: (context, state) {
        if (state.status == AddClientStatus.saved) {
          showMessage(context, 'Client enregistré.');
          Navigator.of(context).pop(state.client);
        } else if (state.status == AddClientStatus.failure) {
          showMessage(context, state.errorMessage ?? 'Erreur.');
        }
      },
      builder: (context, state) {
        final saving = state.status == AddClientStatus.saving;
        return Scaffold(
          appBar: AppBar(title: const Text('Nouveau client', style: TextStyle(fontWeight: FontWeight.w800))),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nom du client *'),
                  validator: _required,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Téléphone *', hintText: '0550 12 34 56'),
                  validator: _required,
                ),
                const SizedBox(height: 14),
                TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'Adresse (facultatif)')),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: TextFormField(controller: _nif, decoration: const InputDecoration(labelText: 'NIF (facultatif)'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextFormField(controller: _rc, decoration: const InputDecoration(labelText: 'RC (facultatif)'))),
                  ],
                ),
                const SizedBox(height: 14),
                MoneyFormField(
                  controller: _limit,
                  label: 'Plafond de crédit (facultatif)',
                  required: false,
                  hint: 'Aucun plafond',
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: saving ? null : _submit,
                  child: saving
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : const Text('Enregistrer le client'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
