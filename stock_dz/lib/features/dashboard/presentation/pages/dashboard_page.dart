import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_tab.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../injection_container.dart';
import '../../../backup/presentation/pages/backup_page.dart';
import '../../../purchase/presentation/pages/purchase_page.dart';
import '../../../shop/presentation/cubit/shop_profile_cubit.dart';
import '../../../shop/presentation/pages/shop_setup_page.dart';
import '../../../stock/presentation/widgets/stock_badge.dart';
import '../cubit/dashboard_cubit.dart';
import 'day_report_page.dart';

/// Artboard 1 · Tableau de bord.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.onSelectTab});

  /// Lets the dashboard switch the bottom-bar tab (e.g. to "Clients").
  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<DashboardCubit>()..load(),
      child: _DashboardView(onSelectTab: onSelectTab),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView({required this.onSelectTab});

  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DashboardCubit>();

    return Scaffold(
      body: BlocBuilder<DashboardCubit, DashboardState>(
        builder: (context, state) {
          final stats = state.stats;
          return RefreshIndicator(
            onRefresh: cubit.load,
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                GreenHeader(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              context.select((ShopProfileCubit c) => c.state.profile?.name ?? ''),
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Sauvegarde',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.cloud_upload_outlined, size: 22, color: Colors.white),
                            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BackupPage())),
                          ),
                          IconButton(
                            tooltip: 'Mon commerce',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.settings_outlined, size: 22, color: Colors.white),
                            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShopSetupPage())),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text('Tableau de bord', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                      Text(DateFormat('EEEE d MMMM y', 'fr').format(DateTime.now()), style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: state.loading
                      ? const Padding(padding: EdgeInsets.all(48), child: LoadingView())
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (state.error != null) ...[
                              Text(state.error!, style: const TextStyle(color: AppColors.red)),
                              const SizedBox(height: 12),
                            ],
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: _StatCard(
                                      'Ventes du jour',
                                      formatMoney(stats.salesToday),
                                      valueColor: AppColors.green,
                                      caption: 'Voir le bénéfice ›',
                                      onTap: () async {
                                        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DayReportPage()));
                                        cubit.load();
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(child: _StatCard('Valeur du stock', formatMoney(stats.stockValue))),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: _StatCard(
                                      'Stock faible',
                                      '${stats.lowStockCount} produit(s)',
                                      valueColor: stats.lowStockCount > 0 ? AppColors.red : AppColors.ink,
                                      background: stats.lowStockCount > 0 ? AppColors.redTint : AppColors.surface,
                                      border: stats.lowStockCount > 0 ? AppColors.redBorder : AppColors.border,
                                      onTap: () => onSelectTab(AppTab.products),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _StatCard(
                                      'Dettes clients',
                                      formatMoney(stats.totalDebt),
                                      valueColor: AppColors.amber,
                                      background: AppColors.amberTint,
                                      border: AppColors.amberBorder,
                                      caption: '${stats.debtorsCount} client(s)',
                                      onTap: () => onSelectTab(AppTab.clients),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    icon: const Icon(Icons.add),
                                    label: const Text('Nouvelle vente'),
                                    onPressed: () => onSelectTab(AppTab.sale),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    icon: const Icon(Icons.move_to_inbox_outlined),
                                    label: const Text('Nouvel achat'),
                                    onPressed: () async {
                                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PurchasePage()));
                                      cubit.load();
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            const Text('À réapprovisionner', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            if (stats.lowStockProducts.isEmpty)
                              const AppCard(child: Text('Tout le stock est au-dessus du seuil.', style: TextStyle(color: AppColors.muted)))
                            else
                              for (final product in stats.lowStockProducts) ...[
                                AppCard(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(product.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                            Text('Seuil : ${product.lowStockThreshold} unités', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                                          ],
                                        ),
                                      ),
                                      StockBadge(product),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                          ],
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(
    this.label,
    this.value, {
    this.valueColor = AppColors.ink,
    this.background = AppColors.surface,
    this.border = AppColors.border,
    this.caption,
    this.onTap,
  });

  final String label;
  final String value;
  final Color valueColor;
  final Color background;
  final Color border;
  final String? caption;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      color: background,
      borderColor: border,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: valueColor)),
          if (caption != null) Text(caption!, style: TextStyle(fontSize: 12, color: valueColor)),
        ],
      ),
    );
  }
}
