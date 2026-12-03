import 'package:equatable/equatable.dart';

import '../../../../core/domain/money.dart';

/// Profit made on one product during the day.
final class ProductProfit extends Equatable {
  const ProductProfit({required this.name, required this.quantity, required this.profit});

  final String name;
  final int quantity;
  final Money profit;

  @override
  List<Object?> get props => [name, quantity, profit];
}

/// Everything the owner wants to know about one day of sales.
final class DayReport extends Equatable {
  const DayReport({
    required this.day,
    required this.invoiceCount,
    required this.salesTtc,
    required this.receivedOnSales,
    required this.debtsCollected,
    required this.newCredit,
    required this.profit,
    required this.products,
  });

  final DateTime day;
  final int invoiceCount;

  /// Total of the invoices issued that day (TTC), paid or not.
  final Money salesTtc;

  /// Money received at the counter for those invoices.
  final Money receivedOnSales;

  /// Money received that day for older debts.
  final Money debtsCollected;

  /// Part of the day's sales left unpaid (new debts).
  final Money newCredit;

  /// Selling price HT minus purchase price, for everything sold that day.
  final Money profit;

  /// Most profitable first.
  final List<ProductProfit> products;

  /// The day's "recette": all the money that came in.
  Money get cashIn => receivedOnSales + debtsCollected;

  @override
  List<Object?> get props =>
      [day, invoiceCount, salesTtc, receivedOnSales, debtsCollected, newCredit, profit, products];
}
