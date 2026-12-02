import '../../../../core/domain/money.dart';
import '../entities/repayment.dart';

/// Decides which invoices a versement pays: the oldest first (FIFO), so the
/// oldest debt, the most likely to be overdue, is settled before newer ones.
/// Pure function: no database, easy to test.
final class RepaymentAllocator {
  const RepaymentAllocator();

  /// [openInvoices] must be sorted oldest first.
  /// Any part of [amount] that exceeds the total debt is simply not allocated.
  List<Allocation> allocate({
    required List<OpenInvoice> openInvoices,
    required Money amount,
  }) {
    final allocations = <Allocation>[];
    var left = amount;

    for (final invoice in openInvoices) {
      if (!left.isPositive) break;

      final applied = left < invoice.remaining ? left : invoice.remaining;
      allocations.add(Allocation(invoiceNumber: invoice.number, amount: applied));
      left = left - applied;
    }
    return allocations;
  }
}
