import '../../../../core/domain/money.dart';
import '../entities/invoice.dart';

abstract interface class SaleRepository {
  /// Next sequential number, e.g. `FA-2026-0001`.
  Future<String> nextInvoiceNumber();

  /// Saves the invoice and decreases the stock of every line, atomically.
  /// Must throw `InsufficientStockException` if the stock changed meanwhile.
  Future<void> save(Invoice invoice);

  /// Sum of the invoices (TTC) issued during the calendar day of [day].
  Future<Money> totalSoldOn(DateTime day);

  /// Latest invoices with their lines and client, newest first.
  Future<List<Invoice>> recent({int limit = 50});
}
