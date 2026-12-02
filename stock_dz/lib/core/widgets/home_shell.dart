import 'package:flutter/material.dart';

import '../../features/clients/presentation/pages/clients_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/sales/presentation/pages/invoices_page.dart';
import '../../features/sales/presentation/pages/sale_page.dart';
import '../../features/stock/presentation/pages/products_page.dart';
import 'app_tab.dart';

/// Bottom navigation with the five main screens. The visible page is rebuilt
/// on every tab change, so its data is always fresh.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = AppTab.dashboard;

  void _select(int index) => setState(() => _index = index);

  Widget _page() => switch (_index) {
        AppTab.dashboard => DashboardPage(onSelectTab: _select),
        AppTab.products => const ProductsPage(),
        AppTab.sale => const SalePage(),
        AppTab.clients => const ClientsPage(),
        _ => const InvoicesPage(),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: KeyedSubtree(key: ValueKey(_index), child: _page()),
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
