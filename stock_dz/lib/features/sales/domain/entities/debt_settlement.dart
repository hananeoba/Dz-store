import '../../../clients/domain/entities/repayment.dart';

/// Money a client hands over at the counter on top of the new invoice, used to
/// pay down older debts. Saved in the same transaction as the sale, so the
/// invoice and the settlement either both exist or neither does.
final class DebtSettlement {
  const DebtSettlement({required this.repayment, required this.allocations});

  final Repayment repayment;

  /// Which old invoices the money pays (oldest first).
  final List<Allocation> allocations;
}
