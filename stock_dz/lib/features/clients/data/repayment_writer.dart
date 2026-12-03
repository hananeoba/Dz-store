import 'package:sqflite/sqflite.dart';

import '../../../core/errors/exceptions.dart';
import '../domain/entities/repayment.dart';

/// Writes a repayment and applies its allocations inside an open transaction.
/// Shared by the "client pays later" screen and the sale screen (old debt paid
/// at the counter), so both follow exactly the same rule.
Future<void> writeRepayment(
  DatabaseExecutor txn,
  Repayment repayment,
  List<Allocation> allocations,
) async {
  await txn.insert('payments', {
    'client_id': repayment.clientId,
    'amount': repayment.amount.centimes,
    'method': repayment.method.name,
    'paid_at': repayment.paidAt.toIso8601String(),
  });

  for (final allocation in allocations) {
    final cents = allocation.amount.centimes;
    // The guard refuses to pay an invoice more than it is worth.
    final updated = await txn.rawUpdate(
      'UPDATE invoices SET amount_paid = amount_paid + ? '
      'WHERE number = ? AND amount_paid + ? <= total_ttc',
      [cents, allocation.invoiceNumber, cents],
    );
    if (updated == 0) {
      // Throwing rolls back the whole transaction.
      throw const InvalidPaymentException('La dette a changé, réessayez.');
    }
  }
}
