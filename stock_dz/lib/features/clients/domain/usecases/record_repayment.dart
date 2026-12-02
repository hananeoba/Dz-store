import '../../../../core/domain/money.dart';
import '../../../../core/domain/payment_method.dart';
import '../../../../core/errors/exceptions.dart';
import '../entities/repayment.dart';
import '../repositories/repayment_repository.dart';
import '../services/repayment_allocator.dart';

/// Records a versement from a client and spreads it over their oldest
/// unpaid invoices.
final class RecordRepayment {
  RecordRepayment(
    this._repayments, {
    RepaymentAllocator allocator = const RepaymentAllocator(),
    DateTime Function() clock = DateTime.now,
  })  : _allocator = allocator,
        _clock = clock;

  final RepaymentRepository _repayments;
  final RepaymentAllocator _allocator;
  final DateTime Function() _clock;

  /// Returns how the amount was spread, so the UI can show "FA-…: −10 000 DA".
  Future<List<Allocation>> call({
    required String clientId,
    required Money amount,
    PaymentMethod method = PaymentMethod.cash,
  }) async {
    if (!amount.isPositive) {
      throw const InvalidPaymentException('Le montant doit être supérieur à zéro.');
    }

    final openInvoices = await _repayments.openInvoices(clientId);
    final owed = openInvoices.map((invoice) => invoice.remaining).total;
    if (amount > owed) {
      throw const InvalidPaymentException('Le versement dépasse la dette du client.');
    }

    final allocations = _allocator.allocate(openInvoices: openInvoices, amount: amount);
    await _repayments.save(
      Repayment(clientId: clientId, amount: amount, method: method, paidAt: _clock()),
      allocations,
    );
    return allocations;
  }
}
