import '../../../../core/domain/money.dart';
import '../../../clients/domain/entities/client_summary.dart';
import '../../../clients/domain/repositories/client_ledger_reader.dart';
import '../../../sales/domain/repositories/sale_repository.dart';
import '../../../stock/domain/repositories/product_repository.dart';
import '../entities/dashboard_stats.dart';

/// Gathers the four numbers of the home screen from the three repositories.
final class GetDashboardStats {
  GetDashboardStats({
    required ProductRepository products,
    required SaleRepository sales,
    required ClientLedgerReader ledger,
    DateTime Function() clock = DateTime.now,
    int maxLowStockShown = 5,
  })  : _products = products,
        _sales = sales,
        _ledger = ledger,
        _clock = clock,
        _maxLowStockShown = maxLowStockShown;

  final ProductRepository _products;
  final SaleRepository _sales;
  final ClientLedgerReader _ledger;
  final DateTime Function() _clock;
  final int _maxLowStockShown;

  Future<DashboardStats> call() async {
    final now = _clock();
    final products = await _products.getAll();
    final summaries = await _ledger.summaries(today: now);
    final salesToday = await _sales.totalSoldOn(now);

    final lowStock = products.where((p) => p.isLowStock || p.isOutOfStock).toList()
      ..sort((a, b) => a.quantity.compareTo(b.quantity));

    return DashboardStats(
      salesToday: salesToday,
      stockValue: products.map((p) => p.purchasePrice * p.quantity).total,
      totalDebt: summaries.map((s) => s.balance).total,
      debtorsCount: summaries.where((s) => s.status != DebtStatus.clear).length,
      lowStockCount: lowStock.length,
      lowStockProducts: lowStock.take(_maxLowStockShown).toList(),
    );
  }
}
