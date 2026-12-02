import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/money.dart';
import '../../domain/entities/client_summary.dart';
import '../../domain/usecases/get_client_summaries.dart';

final class ClientsState extends Equatable {
  const ClientsState({
    this.summaries = const [],
    this.query = '',
    this.filter = DebtFilter.all,
    this.loading = true,
    this.error,
  });

  final List<ClientSummary> summaries;
  final String query;
  final DebtFilter filter;
  final bool loading;
  final String? error;

  Money get totalDebt => summaries.map((s) => s.balance).total;
  int get debtorsCount => summaries.where((s) => s.status != DebtStatus.clear).length;
  int get overdueCount => summaries.where((s) => s.status == DebtStatus.overdue).length;

  List<ClientSummary> get visible {
    final text = query.trim().toLowerCase();
    return summaries.where((summary) {
      final matchesText = text.isEmpty ||
          summary.client.name.toLowerCase().contains(text) ||
          summary.client.phone.contains(text.replaceAll(' ', ''));
      return matchesText && summary.matches(filter);
    }).toList();
  }

  ClientsState copyWith({
    List<ClientSummary>? summaries,
    String? query,
    DebtFilter? filter,
    bool? loading,
    String? error,
  }) =>
      ClientsState(
        summaries: summaries ?? this.summaries,
        query: query ?? this.query,
        filter: filter ?? this.filter,
        loading: loading ?? this.loading,
        error: error,
      );

  @override
  List<Object?> get props => [summaries, query, filter, loading, error];
}

final class ClientsCubit extends Cubit<ClientsState> {
  ClientsCubit(this._getSummaries) : super(const ClientsState());

  final GetClientSummaries _getSummaries;

  Future<void> load() async {
    try {
      emit(state.copyWith(summaries: await _getSummaries(), loading: false));
    } on Object {
      emit(state.copyWith(loading: false, error: 'Impossible de charger les clients.'));
    }
  }

  void search(String query) => emit(state.copyWith(query: query));

  void setFilter(DebtFilter filter) => emit(state.copyWith(filter: filter));
}
