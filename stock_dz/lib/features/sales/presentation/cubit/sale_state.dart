import 'package:equatable/equatable.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/domain/payment_method.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../clients/domain/entities/client.dart';
import '../../../stock/domain/entities/product.dart';
import '../../domain/entities/invoice.dart';

final class CartItem extends Equatable {
  const CartItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  Money get totalHt => product.salePriceHt * quantity;
  Money get vatAmount => totalHt.percent(product.vatRate.percent);

  CartItem withQuantity(int value) => CartItem(product: product, quantity: value);

  @override
  List<Object?> get props => [product, quantity];
}

/// [limitExceeded] means: ask the user "this client will exceed their credit
/// limit, continue?" and call `confirm(overrideLimit: true)` if they accept.
enum SaleStatus { editing, submitting, success, limitExceeded, failure }

final class SaleState extends Equatable {
  const SaleState({
    this.products = const [],
    this.clients = const [],
    this.items = const [],
    this.paymentMode = PaymentMode.cash,
    this.paymentMethod = PaymentMethod.cash,
    this.client,
    this.oldDebt = Money.zero,
    this.oldDebtPayment,
    this.amountPaid,
    this.dueDate,
    this.status = SaleStatus.editing,
    this.invoice,
    this.limitWarning,
    this.errorMessage,
  });

  /// Catalogue and client list shown in the pickers.
  final List<Product> products;
  final List<Client> clients;

  final List<CartItem> items;
  final PaymentMode paymentMode;
  final PaymentMethod paymentMethod;
  final Client? client;

  /// What the selected client already owed before this sale.
  final Money oldDebt;

  /// Extra money received now to pay that old debt (may exceed this invoice).
  final Money? oldDebtPayment;

  /// Amount typed by the user; only meaningful for [PaymentMode.installment].
  final Money? amountPaid;
  final DateTime? dueDate;

  final SaleStatus status;
  final Invoice? invoice;
  final CreditLimitExceededException? limitWarning;
  final String? errorMessage;

  Money get subtotalHt => items.map((item) => item.totalHt).total;
  Money get totalVat => items.map((item) => item.vatAmount).total;
  Money get totalTtc => subtotalHt + totalVat;

  /// What the client pays right now, according to the selected mode.
  Money get paidNow => switch (paymentMode) {
        PaymentMode.cash => totalTtc,
        PaymentMode.credit => Money.zero,
        PaymentMode.installment => amountPaid ?? Money.zero,
      };

  /// What becomes a debt.
  Money get balanceDue => totalTtc - paidNow;

  bool get requiresClient => paymentMode != PaymentMode.cash;

  Money get oldDebtPaid => client == null ? Money.zero : (oldDebtPayment ?? Money.zero);
  bool get oldDebtPaymentTooHigh => oldDebtPaid > oldDebt;
  Money get oldDebtRemaining => oldDebt - oldDebtPaid;

  /// Everything the client hands over: this invoice's part + the old debt.
  Money get totalReceived => paidNow + oldDebtPaid;

  bool get canSubmit {
    if (items.isEmpty || status == SaleStatus.submitting) return false;
    if (requiresClient && client == null) return false;
    if (paymentMode == PaymentMode.installment &&
        (!paidNow.isPositive || !balanceDue.isPositive)) {
      return false;
    }
    if (balanceDue.isPositive && dueDate == null) return false;
    if (oldDebtPaymentTooHigh) return false;
    return true;
  }

  SaleState copyWith({
    List<Product>? products,
    List<Client>? clients,
    List<CartItem>? items,
    PaymentMode? paymentMode,
    PaymentMethod? paymentMethod,
    Client? client,
    bool clearClient = false,
    Money? oldDebt,
    Money? oldDebtPayment,
    bool clearOldDebtPayment = false,
    Money? amountPaid,
    DateTime? dueDate,
    SaleStatus? status,
    Invoice? invoice,
    CreditLimitExceededException? limitWarning,
    String? errorMessage,
  }) =>
      SaleState(
        products: products ?? this.products,
        clients: clients ?? this.clients,
        items: items ?? this.items,
        paymentMode: paymentMode ?? this.paymentMode,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        client: clearClient ? null : (client ?? this.client),
        oldDebt: oldDebt ?? this.oldDebt,
        oldDebtPayment: clearOldDebtPayment ? null : (oldDebtPayment ?? this.oldDebtPayment),
        amountPaid: amountPaid ?? this.amountPaid,
        dueDate: dueDate ?? this.dueDate,
        status: status ?? this.status,
        invoice: invoice ?? this.invoice,
        limitWarning: limitWarning,
        errorMessage: errorMessage,
      );

  @override
  List<Object?> get props => [
        products,
        clients,
        items,
        paymentMode,
        paymentMethod,
        client,
        oldDebt,
        oldDebtPayment,
        amountPaid,
        dueDate,
        status,
        invoice,
        limitWarning,
        errorMessage,
      ];
}
