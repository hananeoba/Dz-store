import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../injection_container.dart';
import '../../domain/backup_service.dart';

/// Save the shop's data to a file (send it by WhatsApp / e-mail / Drive) and
/// restore it later, e.g. on a new phone.
class BackupPage extends StatefulWidget {
  const BackupPage({super.key});

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  final _service = sl<BackupService>();
  bool _busy = false;

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final path = await _service.createBackup();
      await Share.shareXFiles([XFile(path)], text: 'Sauvegarde Stock DZ');
    } on BackupException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) showMessage(context, 'Impossible de créer la sauvegarde.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final picked = await FilePicker.platform.pickFiles();
    final path = picked?.files.single.path;
    if (path == null || !mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remplacer les données ?'),
        content: const Text(
          'Toutes les données actuelles (produits, clients, factures) seront remplacées '
          'par celles de la sauvegarde. Cette action est définitive.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remplacer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await _service.restore(path);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Données restaurées'),
          content: const Text("L'application va se fermer. Rouvrez-la pour retrouver vos données."),
          actions: [
            FilledButton(onPressed: SystemNavigator.pop, child: const Text('Fermer')),
          ],
        ),
      );
    } on BackupException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) showMessage(context, 'Restauration impossible.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sauvegarde')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const AppCard(
            color: AppColors.amberTint,
            borderColor: AppColors.amberBorder,
            child: Text(
              'Vos données sont uniquement sur ce téléphone. Faites une sauvegarde régulièrement '
              "et envoyez-la sur WhatsApp ou par e-mail : si le téléphone est perdu ou réinitialisé, vous pourrez tout récupérer.",
              style: TextStyle(color: AppColors.amber, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.ios_share),
            label: const Text('Sauvegarder et envoyer'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _restore,
            icon: const Icon(Icons.restore),
            label: const Text('Restaurer une sauvegarde'),
          ),
          if (_busy) const Padding(padding: EdgeInsets.only(top: 24), child: LoadingView()),
        ],
      ),
    );
  }
}
