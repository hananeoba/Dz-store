import '../../../core/data/app_database.dart';
import '../../../core/data/date_codec.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/payment_method.dart';
import '../../../core/errors/exceptions.dart';
import '../../clients/data/repayment_writer.dart';
import '../../clients/domain/entities/client.dart';
import '../../stock/domain/entities/product.dart';
import '../domain/entities/debt_settlement.dart';
import '../domain/entities/invoice.dart';
import '../domain/repositories/sale_repository.dart';

final class SqliteSaleRepository implements SaleRepository {
  const SqliteSaleRepository(this._database);

  final AppDatabase _database;

  @override
  Future<String> nextInvoiceNumber() async {
    final db = await _database.instance;
    final year = DateTime.now().year;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM invoices WHERE number LIKE ?',
      ['FA-$year-%'],
    );
    final next = (rows.first['total']! as int) + 1;
    return 'FA-$year-${next.toString().padLeft(4, '0')}';
  }

  @override
  Future<void> save(Invoice invoice, {DebtSettlement? settlement}) async {
    final db = await _database.instance;

    await db.transaction((txn) async {
      if (settlement != null) {
        await writeRepayment(txn, settlement.repayment, settlement.allocations);
      }

      await txn.insert('invoices', {
        'number': invoice.number,
        'issued_at': invoice.issuedAt.toIso8601String(),
        'client_id': invoice.client?.id,
        'customer_name': invoice.customerName,
        'payment_mode': invoice.paymentMode.name,
        'payment_method': invoice.paymentMethod.name,
        'total_ttc': invoice.totalTtc.centimes,
        'amount_paid': invoice.amountPaid.centimes,
        'due_date': invoice.dueDate == null ? null : toDbDate(invoice.dueDate!),
      });

      for (final line in invoice.lines) {
        await txn.insert('invoice_lines', {
          'invoice_number': invoice.number,
          'product_id': line.productId,
          'product_name': line.productName,
          'unit_price_ht': line.unitPriceHt.centimes,
          'quantity': line.quantity,
          'vat_percent': line.vatRate.percent,
          'unit_cost': line.unitCost.centimes,
        });

        // The WHERE clause guards against a concurrent sale emptying the
        // shelf between the use case's check and this write.
        final updated = await txn.rawUpdate(
          'UPDATE products SET quantity = quantity - ? WHERE id = ? AND quantity >= ?',
          [line.quantity, line.productId, line.quantity],
        );
        if (updated == 0) {
          // Throwing rolls back the whole transaction.
          throw InsufficientStockException(
            productName: line.productName,
            requested: line.quantity,
            available: 0,
          );
        }
      }
    });
  }

  @override
  Future<Money> totalSoldOn(DateTime day) async {
    final db = await _database.instance;
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(total_ttc), 0) AS total FROM invoices '
      'WHERE issued_at >= ? AND issued_at < ?',
      [start.toIso8601String(), end.toIso8601String()],
    );
    return Money.centimes(rows.first['total']! as int);
  }

  @override
  Future<List<Invoice>> recent({int limit = 50}) async {
    final db = await _database.instance;
    final rows = await db.rawQuery('''
      SELECT i.*,
        c.id AS c_id, c.name AS c_name, c.phone AS c_phone, c.address AS c_address,
        c.nif AS c_nif, c.rc AS c_rc, c.credit_limit AS c_limit
      FROM invoices i
      LEFT JOIN clients c ON c.id = i.client_id
      ORDER BY i.issued_at DESC
      LIMIT ?
    ''', [limit]);

    final invoices = <Invoice>[];
    for (final row in rows) {
      final lines = await db.query(
        'invoice_lines',
        where: 'invoice_number = ?',
        whereArgs: [row['number']],
        orderBy: 'id',
      );
      invoices.add(_toInvoice(row, lines));
    }
    return invoices;
  }

  Invoice _toInvoice(Map<String, Object?> row, List<Map<String, Object?>> lines) {
    final clientId = row['c_id'] as String?;
    final creditLimit = row['c_limit'] as int?;
    final dueDate = row['due_date'] as String?;

    return Invoice(
      number: row['number']! as String,
      issuedAt: DateTime.parse(row['issued_at']! as String),
      client: clientId == null
          ? null
          : Client(
              id: clientId,
              name: row['c_name']! as String,
              phone: row['c_phone']! as String,
              address: row['c_address'] as String?,
              nif: row['c_nif'] as String?,
              rc: row['c_rc'] as String?,
              creditLimit: creditLimit == null ? null : Money.centimes(creditLimit),
            ),
      customerName: row['customer_name']! as String,
      paymentMode: PaymentMode.values.byName(row['payment_mode']! as String),
      paymentMethod: PaymentMethod.values.byName(row['payment_method']! as String),
      amountPaid: Money.centimes(row['amount_paid']! as int),
      dueDate: dueDate == null ? null : fromDbDate(dueDate),
      lines: [
        for (final line in lines)
          InvoiceLine(
            productId: line['product_id']! as String,
            productName: line['product_name']! as String,
            unitPriceHt: Money.centimes(line['unit_price_ht']! as int),
            quantity: line['quantity']! as int,
            vatRate: VatRate.values.firstWhere((rate) => rate.percent == line['vat_percent']),
            unitCost: Money.centimes(line['unit_cost']! as int),
          ),
      ],
    );
  }
}
