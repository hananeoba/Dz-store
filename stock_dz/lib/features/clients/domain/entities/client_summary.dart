import 'package:equatable/equatable.dart';

import '../../../../core/domain/money.dart';
import 'client.dart';

enum DebtStatus { clear, owing, overdue }

enum DebtFilter { all, withDebt, overdue, clear }

/// Read model for the clients list: who owes what, and since when.
final class ClientSummary extends Equatable {
  const ClientSummary({
    required this.client,
    required this.balance,
    required this.overdueAmount,
    this.nextDueDate,
  });

  final Client client;

  /// Total still owed by the client across all invoices.
  final Money balance;

  /// Part of [balance] whose due date has already passed.
  final Money overdueAmount;

  /// Earliest due date among unpaid invoices.
  final DateTime? nextDueDate;

  DebtStatus get status {
    if (balance.isZero) return DebtStatus.clear;
    return overdueAmount.isPositive ? DebtStatus.overdue : DebtStatus.owing;
  }

  bool get isOverLimit {
    final limit = client.creditLimit;
    return limit != null && balance > limit;
  }

  bool matches(DebtFilter filter) => switch (filter) {
        DebtFilter.all => true,
        DebtFilter.withDebt => status != DebtStatus.clear,
        DebtFilter.overdue => status == DebtStatus.overdue,
        DebtFilter.clear => status == DebtStatus.clear,
      };

  @override
  List<Object?> get props => [client, balance, overdueAmount, nextDueDate];
}
