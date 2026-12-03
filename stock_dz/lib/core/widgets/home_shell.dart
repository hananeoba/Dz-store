import 'dart:async';

import 'package:flutter/material.dart';

import '../../features/clients/presentation/pages/clients_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/dashboard/presentation/pages/day_report_page.dart';
import '../../features/home_widget/domain/repositories/home_screen_widget.dart';
import '../../features/sales/presentation/pages/invoices_page.dart';
import '../../features/sales/presentation/pages/sale_page.dart';
import '../../features/stock/presentation/pages/products_page.dart';
import '../../injection_container.dart';
import 'app_tab.dart';

/// Bottom navigation with the five main screens. The visible page is rebuilt
/// on every tab change, so its data is always fresh. Also reacts to the
/// buttons of the home-screen widget (open the sale, scan, debts, stock…).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = AppTab.dashboard;
  bool _autoScan = false;

  /// Changes on every widget action so the page is rebuilt even when the
  /// requested tab is already open.
  int _nonce = 0;
  StreamSubscription<String>? _widgetActions;

  @override
  void initState() {
    super.initState();
    final source = sl<LaunchActionSource>();
    source.initialAction().then((action) {
      if (action != null && mounted) _onWidgetAction(action);
    });
    _widgetActions = source.actions.listen(_onWidgetAction);
  }

  @override
  void dispose() {
    _widgetActions?.cancel();
    super.dispose();
  }

  void _select(int index) => setState(() {
        _index = index;
        _autoScan = false;
      });

  void _onWidgetAction(String action) {
    if (action == 'report') {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DayReportPage()));
      return;
    }
    final tab = switch (action) {
      'sale' || 'scan' => AppTab.sale,
      'debts' => AppTab.clients,
      'stock' => AppTab.products,
      _ => AppTab.dashboard,
    };
    setState(() {
      _index = tab;
      _autoScan = action == 'scan';
      _nonce++;
    });
  }

  Widget _page() => switch (_index) {
        AppTab.dashboard => DashboardPage(onSelectTab: _select),
        AppTab.products => const ProductsPage(),
        AppTab.sale => SalePage(autoScan: _autoScan),
        AppTab.clients => const ClientsPage(),
        _ => const InvoicesPage(),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: KeyedSubtree(key: ValueKey('$_index-$_nonce'), child: _page()),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Accueil'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Produits'),
          NavigationDestination(icon: Icon(Icons.point_of_sale_outlined), selectedIcon: Icon(Icons.point_of_sale), label: 'Vente'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Clients'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Factures'),
        ],
      ),
    );
  }
}
