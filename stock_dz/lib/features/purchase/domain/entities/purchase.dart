import '../../../../core/domain/money.dart';

final class PurchaseLine {
  const PurchaseLine({
    required this.productId,
    required this.quantity,
    required this.unitCost,
  });

  final String productId;
  final int quantity;
  final Money unitCost;

  Money get total => unitCost * quantity;
}

/// Goods received from a supplier: every line increases the stock.
final class Purchase {
  const Purchase({
    required this.supplierName,
    required this.purchasedAt,
    required this.lines,
  });

  final String supplierName;
  final DateTime purchasedAt;
  final List<PurchaseLine> lines;

  Money get totalHt => lines.map((line) => line.total).total;
}
