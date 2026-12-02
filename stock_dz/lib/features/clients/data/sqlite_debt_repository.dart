import '../../../core/data/app_database.dart';
import '../../../core/data/date_codec.dart';
import '../../../core/domain/money.dart';
import '../../../core/errors/exceptions.dart';
import '../domain/entities/client_summary.dart';
import '../domain/entities/ledger_entry.dart';
import '../domain/entities/repayment.dart';
import '../domain/repositories/client_balance_reader.dart';
import '../domain/repositories/client_ledger_reader.dart';
import '../domain/repositories/repayment_repository.dart';
import 'sqlite_client_repository.dart';

/// One class, three small interfaces. Debt is never stored as a separate
/// number: it is always computed from invoices (total − amount_paid), so it
/// can never drift out of sync.
final class SqliteDebtRepository
    implements ClientBalanceReader, ClientLedgerReader, RepaymentRepository {
  const SqliteDebtRepository(this._database);

  final AppDatabase _database;

  @override
  Future<Money> balanceOf(String clientId) async {
    final db = await _database.instance;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(total_ttc - amount_paid), 0) AS balance '
      'FROM invoices WHERE client_id = ?',
      [clientId],
    );
    return Money.centimes(rows.first['balance']! as int);
  }

  @override
  Future<List<ClientSummary>> summaries({required DateTime today}) async {
    final db = await _database.instance;
    final rows = await db.rawQuery('''
      SELECT c.*,
        COALESCE(SUM(i.total_ttc - i.amount_paid), 0) AS balance,
        COALESCE(SUM(CASE WHEN i.total_ttc > i.amount_paid AND i.due_date < ?
                          THEN i.total_ttc - i.amount_paid ELSE 0 END), 0) AS overdue,
        MIN(CASE WHEN i.total_ttc > i.amount_paid THEN i.due_date END) AS next_due
      FROM clients c
      LEFT JOIN invoices i ON i.client_id = c.id
      GROUP BY c.id
      ORDER BY balance DESC, c.name COLLATE NOCASE
    ''', [toDbDate(today)]);

    return rows.map((row) {
      final nextDue = row['next_due'] as String?;
      return ClientSummary(
        client: clientFromRow(row),
        balance: Money.centimes(row['balance']! as int),
        overdueAmount: Money.centimes(row['overdue']! as int),
        nextDueDate: nextDue == null ? null : fromDbDate(nextDue),
      );
    }).toList();
  }

  @override
  Future<List<LedgerEntry>> history(String clientId) async {
    final db = await _database.instance;
    final invoices = await db.query('invoices', where: 'client_id = ?', whereArgs: [clientId]);
    final payments = await db.query('payments', where: 'client_id = ?', whereArgs: [clientId]);

    final entries = <LedgerEntry>[
      for (final row in invoices)
        LedgerEntry(
          kind: LedgerKind.sale,
          date: DateTime.parse(row['issued_at']! as String),
          reference: row['number']! as String,
          amount: Money.centimes(row['total_ttc']! as int),
          remaining: Money.centimes((row['total_ttc']! as int) - (row['amount_paid']! as int)),
          dueDate: (row['due_date'] as String?) == null
              ? null
              : fromDbDate(row['due_date']! as String),
        ),
      for (final row in payments)
        LedgerEntry(
          kind: LedgerKind.repayment,
          date: DateTime.parse(row['paid_at']! as String),
          reference: '',
          amount: Money.centimes(row['amount']! as int),
        ),
    ]..sort((a, b) => b.date.compareTo(a.date));

    return entries;
  }

  @override
  Future<List<OpenInvoice>> openInvoices(String clientId) async {
    final db = await _database.instance;
    final rows = await db.rawQuery(
      'SELECT number, issued_at, total_ttc - amount_paid AS remaining '
      'FROM invoices WHERE client_id = ? AND total_ttc > amount_paid '
      'ORDER BY issued_at, number',
      [clientId],
    );
    return [
      for (final row in rows)
        OpenInvoice(
          number: row['number']! as String,
          issuedAt: DateTime.parse(row['issued_at']! as String),
          remaining: Money.centimes(row['remaining']! as int),
        ),
    ];
  }

  @override
  Future<void> save(Repayment repayment, List<Allocation> allocations) async {
    final db = await _database.instance;

    await db.transaction((txn) async {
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
    });
  }
}
