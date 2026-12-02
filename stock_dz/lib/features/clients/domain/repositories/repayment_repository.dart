import '../entities/repayment.dart';

abstract interface class RepaymentRepository {
  /// Unpaid invoices of the client, oldest first.
  Future<List<OpenInvoice>> openInvoices(String clientId);

  /// Saves the repayment and applies each [Allocation] to its invoice,
  /// atomically.
  Future<void> save(Repayment repayment, List<Allocation> allocations);
}
