import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/domain/payment_method.dart';
import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/repayment.dart';
import '../../domain/services/repayment_allocator.dart';
import '../../domain/usecases/get_open_invoices.dart';
import '../../domain/usecases/record_repayment.dart';

enum RepaymentStatus { editing, saving, saved, failure }

/// "FA-2026-0031: −10 000 DA, reste 8 000 DA", shown before confirming.
final class RepaymentPreviewLine extends Equatable {
  const RepaymentPreviewLine({
    required this.invoiceNumber,
    required this.applied,
    required this.remainingAfter,
  });

  final String invoiceNumber;
  final Money applied;
  final Money remainingAfter;

  @override
  List<Object?> get props => [invoiceNumber, applied, remainingAfter];
}

final class RepaymentState extends Equatable {
  const RepaymentState({
    this.openInvoices = const [],
    this.amount,
    this.method = PaymentMethod.cash,
    this.status = RepaymentStatus.editing,
    this.loading = true,
    this.errorMessage,
  });

  final List<OpenInvoice> openInvoices;
  final Money? amount;
  final PaymentMethod method;
  final RepaymentStatus status;
  final bool loading;
  final String? errorMessage;

  Money get owed => openInvoices.map((invoice) => invoice.remaining).total;

  bool get isAmountValid {
    final value = amount;
    return value != null && value.isPositive && !(value > owed);
  }

  /// What the debt will be once the versement is recorded.
  Money get newBalance => isAmountValid ? owed - amount! : owed;

  RepaymentState copyWith({
    List<OpenInvoice>? openInvoices,
    Money? amount,
    bool clearAmount = false,
    PaymentMethod? method,
    RepaymentStatus? status,
    bool? loading,
    String? errorMessage,
  }) =>
      RepaymentState(
        openInvoices: openInvoices ?? this.openInvoices,
        amount: clearAmount ? null : (amount ?? this.amount),
        method: method ?? this.method,
        status: status ?? this.status,
        loading: loading ?? this.loading,
        errorMessage: errorMessage,
      );

  @override
  List<Object?> get props => [openInvoices, amount, method, status, loading, errorMessage];
}

final class RepaymentCubit extends Cubit<RepaymentState> {
  RepaymentCubit(
    this._getOpenInvoices,
    this._recordRepayment,
    this.clientId, {
    RepaymentAllocator allocator = const RepaymentAllocator(),
  })  : _allocator = allocator,
        super(const RepaymentState());

  final GetOpenInvoices _getOpenInvoices;
  final RecordRepayment _recordRepayment;
  final String clientId;
  final RepaymentAllocator _allocator;

  Future<void> load() async {
    try {
      emit(state.copyWith(openInvoices: await _getOpenInvoices(clientId), loading: false));
    } on Object {
      emit(state.copyWith(loading: false, status: RepaymentStatus.failure, errorMessage: 'Impossible de charger la dette.'));
    }
  }

  /// Null means the field is empty or not a valid amount.
  void setAmount(Money? amount) {
    emit(amount == null
        ? state.copyWith(clearAmount: true, status: RepaymentStatus.editing)
        : state.copyWith(amount: amount, status: RepaymentStatus.editing));
  }

  void setMethod(PaymentMethod method) => emit(state.copyWith(method: method));

  /// Which invoices the current amount would pay, oldest first.
  List<RepaymentPreviewLine> get preview {
    if (!state.isAmountValid) return const [];

    final allocations = _allocator.allocate(openInvoices: state.openInvoices, amount: state.amount!);
    return [
      for (final allocation in allocations)
        RepaymentPreviewLine(
          invoiceNumber: allocation.invoiceNumber,
          applied: allocation.amount,
          remainingAfter: state.openInvoices
                  .firstWhere((invoice) => invoice.number == allocation.invoiceNumber)
                  .remaining -
              allocation.amount,
        ),
    ];
  }

  Future<void> confirm() async {
    if (!state.isAmountValid || state.status == RepaymentStatus.saving) return;

    emit(state.copyWith(status: RepaymentStatus.saving));
    try {
      await _recordRepayment(clientId: clientId, amount: state.amount!, method: state.method);
      emit(state.copyWith(status: RepaymentStatus.saved));
    } on DomainException catch (error) {
      emit(state.copyWith(status: RepaymentStatus.failure, errorMessage: error.message));
    } on Object {
      emit(state.copyWith(status: RepaymentStatus.failure, errorMessage: "Erreur inattendue, le versement n'a pas été enregistré."));
    }
  }
}
