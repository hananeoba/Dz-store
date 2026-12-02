import '../entities/client_summary.dart';
import '../repositories/client_ledger_reader.dart';

/// Clients with their debt status, optionally filtered
/// (all / with debt / overdue / debt-free).
final class GetClientSummaries {
  GetClientSummaries(this._ledger, {DateTime Function() clock = DateTime.now})
      : _clock = clock;

  final ClientLedgerReader _ledger;
  final DateTime Function() _clock;

  Future<List<ClientSummary>> call({DebtFilter filter = DebtFilter.all}) async {
    final summaries = await _ledger.summaries(today: _clock());
    return summaries.where((summary) => summary.matches(filter)).toList();
  }
}
