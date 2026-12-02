import '../entities/client_summary.dart';
import '../entities/ledger_entry.dart';

/// Read side used by the clients list and the client detail screen.
abstract interface class ClientLedgerReader {
  /// Every client with their balance, biggest debt first.
  /// Invoices due before [today] count as overdue.
  Future<List<ClientSummary>> summaries({required DateTime today});

  /// Invoices and repayments of one client, newest first.
  Future<List<LedgerEntry>> history(String clientId);
}
