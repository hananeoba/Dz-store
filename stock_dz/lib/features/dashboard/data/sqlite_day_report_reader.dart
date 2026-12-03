import '../../../core/data/app_database.dart';
import '../../../core/domain/money.dart';
import '../domain/entities/day_report.dart';
import '../domain/repositories/day_report_reader.dart';

/// Reads the day's figures straight from the sales tables. Read-only.
final class SqliteDayReportReader implements DayReportReader {
  const SqliteDayReportReader(this._database);

  final AppDatabase _database;

  @override
  Future<DayReport> reportFor(DateTime day) async {
    final db = await _database.instance;
    final start = DateTime(day.year, day.month, day.day);
    final range = [start.toIso8601String(), start.add(const Duration(days: 1)).toIso8601String()];

    final sales = (await db.rawQuery('''
      SELECT COUNT(*) AS n,
             COALESCE(SUM(total_ttc), 0) AS total,
             COALESCE(SUM(amount_paid), 0) AS received
      FROM invoices WHERE issued_at >= ? AND issued_at < ?
    ''', range)).first;

    final collected = (await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM payments WHERE paid_at >= ? AND paid_at < ?',
      range,
    )).first;

    final lines = await db.rawQuery('''
      SELECT l.product_name AS name,
             SUM(l.quantity) AS qty,
             SUM((l.unit_price_ht - l.unit_cost) * l.quantity) AS profit
      FROM invoice_lines l
      JOIN invoices i ON i.number = l.invoice_number
      WHERE i.issued_at >= ? AND i.issued_at < ?
      GROUP BY l.product_id, l.product_name
      ORDER BY profit DESC, name COLLATE NOCASE
    ''', range);

    final products = [
      for (final row in lines)
        ProductProfit(
          name: row['name']! as String,
          quantity: row['qty']! as int,
          profit: Money.centimes(row['profit']! as int),
        ),
    ];

    final total = Money.centimes(sales['total']! as int);
    final received = Money.centimes(sales['received']! as int);

    return DayReport(
      day: start,
      invoiceCount: sales['n']! as int,
      salesTtc: total,
      receivedOnSales: received,
      debtsCollected: Money.centimes(collected['total']! as int),
      newCredit: total - received,
      profit: products.map((p) => p.profit).total,
      products: products,
    );
  }
}
