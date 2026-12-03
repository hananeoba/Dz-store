import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/brand_logo.dart';
import '../../../sales/domain/entities/shop_profile.dart';
import '../cubit/shop_profile_cubit.dart';

/// First-run setup (`onboarding: true`, no back button) and the
/// "Mon commerce" settings screen (edit mode, pops when saved).
class ShopSetupPage extends StatefulWidget {
  const ShopSetupPage({super.key, this.onboarding = false});

  final bool onboarding;

  @override
  State<ShopSetupPage> createState() => _ShopSetupPageState();
}

class _ShopSetupPageState extends State<ShopSetupPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: _initial?.name);
  late final _owner = TextEditingController(text: _initial?.ownerName);
  late final _phone = TextEditingController(text: _initial?.phone);
  late final _address = TextEditingController(text: _initial?.address);
  late final _rc = TextEditingController(text: _initial?.rc);
  late final _nif = TextEditingController(text: _initial?.nif);
  late final _nis = TextEditingController(text: _initial?.nis);
  late final _ai = TextEditingController(text: _initial?.ai);

  ShopProfile? get _initial => context.read<ShopProfileCubit>().state.profile;

  @override
  void dispose() {
    for (final c in [_name, _owner, _phone, _address, _rc, _nif, _nis, _ai]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v) => (v ?? '').trim().isEmpty ? 'Obligatoire' : null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final cubit = context.read<ShopProfileCubit>();
    final ok = await cubit.save(
      name: _name.text,
      ownerName: _owner.text,
      phone: _phone.text,
      address: _address.text,
      rc: _rc.text,
      nif: _nif.text,
      nis: _nis.text,
      ai: _ai.text,
    );
    if (!mounted) return;

    if (!ok) {
      showMessage(context, cubit.state.errorMessage ?? 'Erreur.');
    } else if (!widget.onboarding) {
      showMessage(context, 'Informations enregistrées.');
      Navigator.of(context).pop();
    }
    // Onboarding: the app gate swaps this page for the home screen by itself.
  }

  Widget _field(TextEditingController c, String label, {bool required = false, TextInputType? type, String? hint, TextCapitalization caps = TextCapitalization.none}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        keyboardType: type,
        textCapitalization: caps,
        decoration: InputDecoration(labelText: required ? '$label *' : '$label (facultatif)', hintText: hint),
        validator: required ? _required : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saving = context.select((ShopProfileCubit c) => c.state.saving);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.onboarding,
        title: Text(widget.onboarding ? 'Bienvenue' : 'Mon commerce', style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (widget.onboarding) ...[
              const SizedBox(height: 8),
              const Center(child: BrandLogo(size: 88)),
              const SizedBox(height: 8),
              const Center(child: Text('Stock DZ', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.green))),
              const SizedBox(height: 16),
            ],
            if (widget.onboarding) ...[
              const Text('Configurons votre commerce', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text(
                'Ces informations apparaissent sur vos factures. Vous pourrez les modifier plus tard.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
            ],
            _field(_name, 'Nom du commerce', required: true, caps: TextCapitalization.words),
            _field(_owner, 'Votre nom', required: true, caps: TextCapitalization.words),
            _field(_phone, 'Téléphone', required: true, type: TextInputType.phone, hint: '0550 12 34 56'),
            _field(_address, 'Adresse', required: true, caps: TextCapitalization.sentences, hint: 'Rue, commune, wilaya'),
            const SizedBox(height: 6),
            const Text('Identifiants légaux', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text("Imprimés sur la facture s'ils sont remplis.", style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 12),
            _field(_rc, 'N° RC (registre du commerce)'),
            _field(_nif, 'N° NIF'),
            _field(_nis, 'N° NIS'),
            _field(_ai, "N° AI (article d'imposition)"),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: saving ? null : _submit,
              child: saving
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  : Text(widget.onboarding ? 'Commencer' : 'Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
