import '../entities/ledger_entry.dart';
import '../repositories/client_ledger_reader.dart';

final class GetClientHistory {
  const GetClientHistory(this._ledger);

  final ClientLedgerReader _ledger;

  Future<List<LedgerEntry>> call(String clientId) => _ledger.history(clientId);
}
