import '../../../../core/domain/money.dart';
import '../../../../core/domain/payment_method.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../clients/domain/entities/client.dart';
import '../../../clients/domain/repositories/client_balance_reader.dart';
import '../../../stock/domain/entities/product.dart';
import '../../../stock/domain/repositories/product_repository.dart';
import '../entities/invoice.dart';
import '../repositories/sale_repository.dart';

final class SaleItem {
  const SaleItem({required this.productId, required this.quantity});
  final String productId;
  final int quantity;
}

final class SaleRequest {
  const SaleRequest({
    required this.items,
    required this.paymentMode,
    this.paymentMethod = PaymentMethod.cash,
    this.client,
    this.amountPaid,
    this.dueDate,
    this.allowOverLimit = false,
  });

  final List<SaleItem> items;
  final PaymentMode paymentMode;

  /// How the money paid now is received.
  final PaymentMethod paymentMethod;

  /// Required for credit and installment sales; optional for cash.
  final Client? client;

  /// Only read for [PaymentMode.installment].
  final Money? amountPaid;

  /// Required whenever part of the total stays unpaid.
  final DateTime? dueDate;

  /// Set to true after the user accepted the credit-limit warning.
  final bool allowOverLimit;
}

/// Sells products: checks stock and payment rules, builds the invoice, then
/// lets the repository persist it and decrease the stock in one transaction.
final class SellProducts {
  SellProducts({
    required ProductRepository products,
    required SaleRepository sales,
    required ClientBalanceReader balances,
    DateTime Function() clock = DateTime.now,
  })  : _products = products,
        _sales = sales,
        _balances = balances,
        _clock = clock;

  static const walkInCustomer = 'Client de passage';

  final ProductRepository _products;
  final SaleRepository _sales;
  final ClientBalanceReader _balances;
  final DateTime Function() _clock;

  Future<Invoice> call(SaleRequest request) async {
    if (request.items.isEmpty) throw const EmptyCartException();

    final found = await _products.getByIds(request.items.map((i) => i.productId));
    final productsById = {for (final product in found) product.id: product};
    final lines = [for (final item in request.items) _toLine(productsById, item)];

    final totalTtc = lines.map((line) => line.totalTtc).total;
    final amountPaid = _amountPaidNow(request, totalTtc);
    final balanceDue = totalTtc - amountPaid;

    _validatePayment(request, totalTtc, amountPaid, balanceDue);
    if (balanceDue.isPositive) {
      await _checkCreditLimit(request, balanceDue);
    }

    final invoice = Invoice(
      number: await _sales.nextInvoiceNumber(),
      issuedAt: _clock(),
      client: request.client,
      customerName: request.client?.name ?? walkInCustomer,
      paymentMode: request.paymentMode,
      paymentMethod: request.paymentMethod,
      amountPaid: amountPaid,
      dueDate: balanceDue.isPositive ? request.dueDate : null,
      lines: lines,
    );

    await _sales.save(invoice);
    return invoice;
  }

  Money _amountPaidNow(SaleRequest request, Money total) => switch (request.paymentMode) {
        PaymentMode.cash => total,
        PaymentMode.credit => Money.zero,
        PaymentMode.installment => request.amountPaid ?? Money.zero,
      };

  void _validatePayment(SaleRequest request, Money total, Money paid, Money balance) {
    if (request.paymentMode == PaymentMode.installment &&
        (!paid.isPositive || !(paid < total))) {
      throw const InvalidPaymentException(
        'Le versement doit être supérieur à 0 et inférieur au total.',
      );
    }
    if (request.paymentMode != PaymentMode.cash && request.client == null) {
      throw const InvalidPaymentException(
        'Choisissez un client pour une vente à crédit ou avec versement.',
      );
    }
    if (balance.isPositive && request.dueDate == null) {
      throw const InvalidPaymentException("Indiquez la date d'échéance du reste à payer.");
    }
  }

  /// Soft rule: the first attempt throws so the UI can warn the shop owner;
  /// they may then confirm, which re-sends the request with `allowOverLimit`.
  Future<void> _checkCreditLimit(SaleRequest request, Money newDebt) async {
    final client = request.client!;
    final limit = client.creditLimit;
    if (limit == null || request.allowOverLimit) return;

    final projected = (await _balances.balanceOf(client.id)) + newDebt;
    if (projected > limit) {
      throw CreditLimitExceededException(
        clientName: client.name,
        limit: limit,
        projectedBalance: projected,
      );
    }
  }

  InvoiceLine _toLine(Map<String, Product> productsById, SaleItem item) {
    final product = productsById[item.productId];
    if (product == null) throw ProductNotFoundException(item.productId);

    product.ensureAvailable(item.quantity);

    return InvoiceLine(
      productId: product.id,
      productName: product.name,
      unitPriceHt: product.salePriceHt,
      quantity: item.quantity,
      vatRate: product.vatRate,
    );
  }
}
