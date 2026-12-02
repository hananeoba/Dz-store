import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/invoice.dart';
import '../../domain/usecases/get_recent_invoices.dart';

final class InvoicesState extends Equatable {
  const InvoicesState({this.invoices = const [], this.loading = true, this.error});

  final List<Invoice> invoices;
  final bool loading;
  final String? error;

  @override
  List<Object?> get props => [invoices, loading, error];
}

final class InvoicesCubit extends Cubit<InvoicesState> {
  InvoicesCubit(this._getRecentInvoices) : super(const InvoicesState());

  final GetRecentInvoices _getRecentInvoices;

  Future<void> load() async {
    try {
      emit(InvoicesState(invoices: await _getRecentInvoices(), loading: false));
    } on Object {
      emit(const InvoicesState(loading: false, error: 'Impossible de charger les factures.'));
    }
  }
}
