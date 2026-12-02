import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/client_summary.dart';
import '../../domain/entities/ledger_entry.dart';
import '../../domain/usecases/get_client_history.dart';
import '../../domain/usecases/get_client_summaries.dart';

final class ClientDetailState extends Equatable {
  const ClientDetailState({this.summary, this.history = const [], this.loading = true, this.error});

  final ClientSummary? summary;
  final List<LedgerEntry> history;
  final bool loading;
  final String? error;

  @override
  List<Object?> get props => [summary, history, loading, error];
}

final class ClientDetailCubit extends Cubit<ClientDetailState> {
  ClientDetailCubit(this._getSummaries, this._getHistory, this.clientId)
      : super(const ClientDetailState());

  final GetClientSummaries _getSummaries;
  final GetClientHistory _getHistory;
  final String clientId;

  Future<void> load() async {
    try {
      final summaries = await _getSummaries();
      final history = await _getHistory(clientId);
      final matches = summaries.where((summary) => summary.client.id == clientId);
      emit(ClientDetailState(
        summary: matches.isEmpty ? null : matches.first,
        history: history,
        loading: false,
      ));
    } on Object {
      emit(const ClientDetailState(loading: false, error: 'Impossible de charger ce client.'));
    }
  }
}
