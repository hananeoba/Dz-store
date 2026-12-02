import '../entities/repayment.dart';
import '../repositories/repayment_repository.dart';

/// Unpaid invoices of a client, oldest first (what a versement will pay).
final class GetOpenInvoices {
  const GetOpenInvoices(this._repayments);

  final RepaymentRepository _repayments;

  Future<List<OpenInvoice>> call(String clientId) => _repayments.openInvoices(clientId);
}
