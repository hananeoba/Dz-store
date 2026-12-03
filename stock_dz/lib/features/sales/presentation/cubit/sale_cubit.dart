import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/domain/payment_method.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../clients/domain/entities/client.dart';
import '../../../clients/domain/repositories/client_balance_reader.dart';
import '../../../clients/domain/usecases/get_clients.dart';
import '../../../stock/domain/entities/product.dart';
import '../../../stock/domain/usecases/get_products.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/usecases/sell_products.dart';
import 'sale_state.dart';

/// Holds the cart and payment choices of the sale screen. It knows nothing
/// about SQLite or PDF: it only talks to use cases.
enum ScanOutcome { added, notFound, outOfStock, stockLimit }

final class ScanResult {
  const ScanResult(this.outcome, {this.product, required this.code});

  final ScanOutcome outcome;
  final Product? product;
  final String code;

  bool get isOk => outcome == ScanOutcome.added;

  String get message => switch (outcome) {
        ScanOutcome.added => '${product!.name} ajouté',
        ScanOutcome.notFound => 'Code inconnu : $code',
        ScanOutcome.outOfStock => '${product!.name} est épuisé',
        ScanOutcome.stockLimit => 'Stock maximum atteint pour ${product!.name}',
      };
}

final class SaleCubit extends Cubit<SaleState> {
  SaleCubit(
    this._sellProducts,
    this._getProducts,
    this._getClients,
    this._balances, {
    DateTime Function() clock = DateTime.now,
    int defaultDueDays = 15,
  })  : _clock = clock,
        _defaultDueDays = defaultDueDays,
        super(const SaleState());

  final SellProducts _sellProducts;
  final GetProducts _getProducts;
  final GetClients _getClients;
  final ClientBalanceReader _balances;
  final DateTime Function() _clock;
  final int _defaultDueDays;

  // ── Loading ────────────────────────────────────────────────────────────

  /// Loads the catalogue and the client list. Keeps what the user already typed.
  Future<void> load() async {
    try {
      final products = await _getProducts();
      final clients = await _getClients();
      emit(state.copyWith(products: products, clients: clients));
    } on Object {
      emit(state.copyWith(status: SaleStatus.failure, errorMessage: 'Impossible de charger les données.'));
    }
  }

  /// Starts a fresh sale (after an invoice was issued).
  Future<void> reset() async {
    emit(const SaleState());
    await load();
  }

  // ── Cart ───────────────────────────────────────────────────────────────

  void addProduct(Product product) {
    if (product.isOutOfStock) return;

    final existing = state.items.where((item) => item.product.id == product.id);
    if (existing.isEmpty) {
      emit(state.copyWith(
        items: [...state.items, CartItem(product: product, quantity: 1)],
        status: SaleStatus.editing,
      ));
    } else {
      increment(product.id);
    }
  }

  /// Adds the product with this barcode. Used by the camera and by keyboard
  /// scanners; the result tells the screen what to say ("Ajouté", "Code inconnu"…).
  ScanResult addByBarcode(String barcode) {
    final code = barcode.trim();
    final matches = state.products.where((p) => p.barcode == code);
    if (matches.isEmpty) return ScanResult(ScanOutcome.notFound, code: code);

    final product = matches.first;
    if (product.isOutOfStock) return ScanResult(ScanOutcome.outOfStock, product: product, code: code);

    final inCart = state.items.where((item) => item.product.id == product.id);
    if (inCart.isNotEmpty && inCart.first.quantity >= product.quantity) {
      return ScanResult(ScanOutcome.stockLimit, product: product, code: code);
    }

    addProduct(product);
    return ScanResult(ScanOutcome.added, product: product, code: code);
  }

  void increment(String productId) => _changeQuantity(productId, 1);

  void decrement(String productId) => _changeQuantity(productId, -1);

  // ── Payment ────────────────────────────────────────────────────────────

  /// Espèces / Crédit / Versement. Credit and versement get a default due
  /// date so the shop owner only has to change it when the client asks.
  void selectMode(PaymentMode mode) {
    final needsDueDate = mode != PaymentMode.cash;
    emit(state.copyWith(
      paymentMode: mode,
      dueDate: state.dueDate ?? (needsDueDate ? _clock().add(Duration(days: _defaultDueDays)) : null),
      status: SaleStatus.editing,
    ));
  }

  void selectMethod(PaymentMethod method) => emit(state.copyWith(paymentMethod: method));

  /// Selects the client and looks up what they already owe, so the cashier can
  /// see the old credit and take a payment on it.
  Future<void> selectClient(Client client) async {
    emit(state.copyWith(
      client: client,
      oldDebt: Money.zero,
      clearOldDebtPayment: true,
      status: SaleStatus.editing,
    ));
    try {
      final debt = await _balances.balanceOf(client.id);
      if (state.client?.id == client.id) emit(state.copyWith(oldDebt: debt));
    } on Object {
      // The sale still works without the old-debt line.
    }
  }

  /// Back to a walk-in customer (cash sales only).
  void clearClient() => emit(state.copyWith(
        clearClient: true,
        oldDebt: Money.zero,
        clearOldDebtPayment: true,
        status: SaleStatus.editing,
      ));

  /// A client just created from the sale form: add it to the list and select it.
  void clientCreated(Client client) {
    emit(state.copyWith(
      clients: [...state.clients, client],
      client: client,
      oldDebt: Money.zero,
      clearOldDebtPayment: true,
      status: SaleStatus.editing,
    ));
  }

  /// Money received now for the client's old debt. Null / zero clears it.
  void setOldDebtPayment(Money? amount) {
    final none = amount == null || !amount.isPositive;
    emit(state.copyWith(oldDebtPayment: none ? null : amount, clearOldDebtPayment: none));
  }

  /// Amount paid now, for a versement.
  void setAmountPaid(Money amount) => emit(state.copyWith(amountPaid: amount));

  void setDueDate(DateTime date) => emit(state.copyWith(dueDate: date));

  // ── Submit ─────────────────────────────────────────────────────────────

  /// Pass `overrideLimit: true` after the user accepted the credit-limit
  /// warning (state.status == SaleStatus.limitExceeded).
  Future<void> confirm({bool overrideLimit = false}) async {
    if (!state.canSubmit) return;

    emit(state.copyWith(status: SaleStatus.submitting));
    try {
      final invoice = await _sellProducts(
        SaleRequest(
          items: [
            for (final item in state.items)
              SaleItem(productId: item.product.id, quantity: item.quantity),
          ],
          paymentMode: state.paymentMode,
          paymentMethod: state.paymentMethod,
          client: state.client,
          amountPaid: state.paymentMode == PaymentMode.installment ? state.paidNow : null,
          dueDate: state.balanceDue.isPositive ? state.dueDate : null,
          oldDebtPayment: state.oldDebtPaid.isPositive ? state.oldDebtPaid : null,
          allowOverLimit: overrideLimit,
        ),
      );
      emit(state.copyWith(status: SaleStatus.success, invoice: invoice));
    } on CreditLimitExceededException catch (warning) {
      emit(state.copyWith(
        status: SaleStatus.limitExceeded,
        limitWarning: warning,
        errorMessage: warning.message,
      ));
    } on DomainException catch (error) {
      emit(state.copyWith(status: SaleStatus.failure, errorMessage: error.message));
    } on Object {
      emit(state.copyWith(status: SaleStatus.failure, errorMessage: "Erreur inattendue, la vente n'a pas été enregistrée."));
    }
  }

  /// The user refused to go over the credit limit.
  void dismissWarning() => emit(state.copyWith(status: SaleStatus.editing));

  void _changeQuantity(String productId, int delta) {
    final items = <CartItem>[];
    for (final item in state.items) {
      if (item.product.id != productId) {
        items.add(item);
        continue;
      }
      final quantity = item.quantity + delta;
      final withinStock = quantity <= item.product.quantity;
      if (quantity > 0 && withinStock) {
        items.add(item.withQuantity(quantity));
      } else if (quantity > 0) {
        items.add(item); // already at the stock limit
      } // quantity == 0 removes the line
    }
    emit(state.copyWith(items: items, status: SaleStatus.editing));
  }
}
