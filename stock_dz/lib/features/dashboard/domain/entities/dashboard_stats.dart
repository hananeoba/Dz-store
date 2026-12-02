import 'package:equatable/equatable.dart';

import '../../../../core/domain/money.dart';
import '../../../stock/domain/entities/product.dart';

final class DashboardStats extends Equatable {
  const DashboardStats({
    required this.salesToday,
    required this.stockValue,
    required this.totalDebt,
    required this.debtorsCount,
    required this.lowStockCount,
    required this.lowStockProducts,
  });

  static const empty = DashboardStats(
    salesToday: Money.zero,
    stockValue: Money.zero,
    totalDebt: Money.zero,
    debtorsCount: 0,
    lowStockCount: 0,
    lowStockProducts: [],
  );

  final Money salesToday;

  /// Stock valued at purchase price.
  final Money stockValue;

  /// Total owed by all clients.
  final Money totalDebt;
  final int debtorsCount;

  /// Products at or below their alert threshold (out of stock included).
  final int lowStockCount;

  /// The most urgent ones, emptiest first.
  final List<Product> lowStockProducts;

  @override
  List<Object?> get props =>
      [salesToday, stockValue, totalDebt, debtorsCount, lowStockCount, lowStockProducts];
}
