import '../../../../core/domain/money.dart';
import '../entities/debt_settlement.dart';
import '../entities/invoice.dart';

abstract interface class SaleRepository {
  /// Next sequential number, e.g. `FA-2026-0001`.
  Future<String> nextInvoiceNumber();

  /// Saves the invoice and decreases the stock of every line, atomically.
  /// When [settlement] is given, the payment of old debts is saved in the same
  /// transaction. Must throw `InsufficientStockException` if the stock changed
  /// meanwhile.
  Future<void> save(Invoice invoice, {DebtSettlement? settlement});

  /// Sum of the invoices (TTC) issued during the calendar day of [day].
  Future<Money> totalSoldOn(DateTime day);

  /// Latest invoices with their lines and client, newest first.
  Future<List<Invoice>> recent({int limit = 50});
}
