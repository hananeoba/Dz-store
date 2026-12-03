import 'package:flutter_test/flutter_test.dart';
import 'package:stock_dz/core/domain/money.dart';
import 'package:stock_dz/core/errors/exceptions.dart';
import 'package:stock_dz/features/clients/domain/entities/client.dart';
import 'package:stock_dz/features/clients/domain/entities/repayment.dart';
import 'package:stock_dz/features/clients/domain/repositories/client_balance_reader.dart';
import 'package:stock_dz/features/clients/domain/repositories/repayment_repository.dart';
import 'package:stock_dz/features/sales/data/french_amount_in_words.dart';
import 'package:stock_dz/features/sales/domain/entities/debt_settlement.dart';
import 'package:stock_dz/features/sales/domain/entities/invoice.dart';
import 'package:stock_dz/features/sales/domain/repositories/sale_repository.dart';
import 'package:stock_dz/features/sales/domain/usecases/sell_products.dart';
import 'package:stock_dz/features/stock/domain/entities/product.dart';
import 'package:stock_dz/features/stock/domain/repositories/product_repository.dart';

class _FakeProducts implements ProductRepository {
  _FakeProducts(this.items);
  final List<Product> items;

  @override
  Future<void> add(Product product) async => items.add(product);

  @override
  Future<List<Product>> getAll() async => items;

  @override
  Future<List<Product>> getByIds(Iterable<String> ids) async =>
      items.where((product) => ids.contains(product.id)).toList();
}

class _FakeSales implements SaleRepository {
  final saved = <Invoice>[];
  DebtSettlement? lastSettlement;

  @override
  Future<String> nextInvoiceNumber() async => 'FA-2026-0001';

  @override
  Future<void> save(Invoice invoice, {DebtSettlement? settlement}) async {
    saved.add(invoice);
    lastSettlement = settlement;
  }

  @override
  Future<Money> totalSoldOn(DateTime day) async => Money.zero;

  @override
  Future<List<Invoice>> recent({int limit = 50}) async => saved;
}

class _FakeBalances implements ClientBalanceReader {
  _FakeBalances(this.balance);
  final Money balance;

  @override
  Future<Money> balanceOf(String clientId) async => balance;
}

class _FakeRepayments implements RepaymentRepository {
  _FakeRepayments(this.open);
  final List<OpenInvoice> open;

  @override
  Future<List<OpenInvoice>> openInvoices(String clientId) async => open;

  @override
  Future<void> save(Repayment repayment, List<Allocation> allocations) async {}
}

void main() {
  const oil = Product(
    id: 'oil',
    name: 'Huile de table 5 L',
    barcode: 'HUI-005',
    category: 'Épicerie',
    purchasePrice: Money.dinars(900),
    salePriceHt: Money.dinars(1000),
    quantity: 24,
    lowStockThreshold: 10,
  );

  const karim = Client(id: 'c1', name: 'Karim Benali', phone: '0550123456');
  const limitedKarim = Client(
    id: 'c1',
    name: 'Karim Benali',
    phone: '0550123456',
    creditLimit: Money.dinars(3000),
  );

  const twoBottles = [SaleItem(productId: 'oil', quantity: 2)]; // 2 000 HT → 2 380 TTC
  final dueDate = DateTime(2026, 12, 20);

  late _FakeSales sales;

  // Two old unpaid invoices: 1 000 DA (older) and 500 DA.
  final oldInvoices = [
    OpenInvoice(number: 'FA-2026-0001', issuedAt: DateTime(2026, 10, 1), remaining: const Money.dinars(1000)),
    OpenInvoice(number: 'FA-2026-0002', issuedAt: DateTime(2026, 10, 5), remaining: const Money.dinars(500)),
  ];

  SellProducts build({Money balance = Money.zero, List<OpenInvoice> open = const []}) {
    sales = _FakeSales();
    return SellProducts(
      products: _FakeProducts([oil]),
      sales: sales,
      balances: _FakeBalances(balance),
      repayments: _FakeRepayments(open),
    );
  }

  group('cash', () {
    test('computes HT, TVA 19 %, TTC and leaves no debt', () async {
      final invoice = await build()(const SaleRequest(
        items: twoBottles,
        paymentMode: PaymentMode.cash,
      ));

      expect(invoice.subtotalHt, const Money.dinars(2000));
      expect(invoice.totalVat, const Money.dinars(380));
      expect(invoice.totalTtc, const Money.dinars(2380));
      expect(invoice.amountPaid, const Money.dinars(2380));
      expect(invoice.balanceDue, Money.zero);
      expect(invoice.customerName, SellProducts.walkInCustomer);
      expect(sales.saved, hasLength(1));
    });
  });

  group('credit (whole total is a debt)', () {
    test('nothing is paid now and the full total is due', () async {
      final invoice = await build()(SaleRequest(
        items: twoBottles,
        paymentMode: PaymentMode.credit,
        client: karim,
        dueDate: dueDate,
      ));

      expect(invoice.amountPaid, Money.zero);
      expect(invoice.balanceDue, const Money.dinars(2380));
      expect(invoice.dueDate, dueDate);
      expect(invoice.customerName, 'Karim Benali');
    });

    test('requires a client', () {
      expect(
        () => build()(SaleRequest(
          items: twoBottles,
          paymentMode: PaymentMode.credit,
          dueDate: dueDate,
        )),
        throwsA(isA<InvalidPaymentException>()),
      );
    });

    test('requires a due date', () {
      expect(
        () => build()(const SaleRequest(
          items: twoBottles,
          paymentMode: PaymentMode.credit,
          client: karim,
        )),
        throwsA(isA<InvalidPaymentException>()),
      );
    });
  });

  group('versement (part paid now, rest is a debt)', () {
    test('the unpaid rest becomes the debt', () async {
      final invoice = await build()(SaleRequest(
        items: twoBottles,
        paymentMode: PaymentMode.installment,
        client: karim,
        amountPaid: const Money.dinars(1000),
        dueDate: dueDate,
      ));

      expect(invoice.amountPaid, const Money.dinars(1000));
      expect(invoice.balanceDue, const Money.dinars(1380));
    });

    test('rejects a versement equal to or above the total', () {
      expect(
        () => build()(SaleRequest(
          items: twoBottles,
          paymentMode: PaymentMode.installment,
          client: karim,
          amountPaid: const Money.dinars(2380),
          dueDate: dueDate,
        )),
        throwsA(isA<InvalidPaymentException>()),
      );
    });

    test('rejects a versement of zero', () {
      expect(
        () => build()(SaleRequest(
          items: twoBottles,
          paymentMode: PaymentMode.installment,
          client: karim,
          amountPaid: Money.zero,
          dueDate: dueDate,
        )),
        throwsA(isA<InvalidPaymentException>()),
      );
    });
  });

  group('credit limit', () {
    test('warns when the new debt would exceed the limit', () {
      // existing debt 1 000 DA + new debt 2 380 DA = 3 380 > limit 3 000
      expect(
        () => build(balance: const Money.dinars(1000))(SaleRequest(
          items: twoBottles,
          paymentMode: PaymentMode.credit,
          client: limitedKarim,
          dueDate: dueDate,
        )),
        throwsA(
          isA<CreditLimitExceededException>().having(
            (e) => e.projectedBalance,
            'projectedBalance',
            const Money.dinars(3380),
          ),
        ),
      );
    });

    test('goes through once the user accepted the warning', () async {
      final invoice = await build(balance: const Money.dinars(1000))(SaleRequest(
        items: twoBottles,
        paymentMode: PaymentMode.credit,
        client: limitedKarim,
        dueDate: dueDate,
        allowOverLimit: true,
      ));

      expect(invoice.balanceDue, const Money.dinars(2380));
    });

    test('a client without limit is never warned', () async {
      final invoice = await build(balance: const Money.dinars(900000))(SaleRequest(
        items: twoBottles,
        paymentMode: PaymentMode.credit,
        client: karim,
        dueDate: dueDate,
      ));

      expect(invoice.balanceDue, const Money.dinars(2380));
    });
  });

  group('old debt paid at the counter', () {
    test('a payment bigger than the new bill goes to the oldest invoices first', () async {
      // Bill 2 380 DA paid in full + 1 200 DA extra for the old debt.
      final invoice = await build(open: oldInvoices)(SaleRequest(
        items: twoBottles,
        paymentMode: PaymentMode.cash,
        client: karim,
        oldDebtPayment: const Money.dinars(1200),
      ));

      expect(invoice.balanceDue, Money.zero);
      final settlement = sales.lastSettlement!;
      expect(settlement.repayment.amount, const Money.dinars(1200));
      expect(settlement.repayment.clientId, 'c1');
      expect(settlement.allocations.map((a) => a.invoiceNumber), ['FA-2026-0001', 'FA-2026-0002']);
      expect(settlement.allocations.map((a) => a.amount), [const Money.dinars(1000), const Money.dinars(200)]);
    });

    test('no extra payment means no settlement', () async {
      await build(open: oldInvoices)(const SaleRequest(items: twoBottles, paymentMode: PaymentMode.cash, client: karim));
      expect(sales.lastSettlement, isNull);
    });

    test('rejects more than the client owes', () {
      expect(
        () => build(open: oldInvoices)(const SaleRequest(
          items: twoBottles,
          paymentMode: PaymentMode.cash,
          client: karim,
          oldDebtPayment: Money.dinars(1501),
        )),
        throwsA(isA<InvalidPaymentException>()),
      );
    });

    test('needs a client', () {
      expect(
        () => build(open: oldInvoices)(const SaleRequest(
          items: twoBottles,
          paymentMode: PaymentMode.cash,
          oldDebtPayment: Money.dinars(100),
        )),
        throwsA(isA<InvalidPaymentException>()),
      );
    });

    test('the credit limit counts the debt that was just paid', () async {
      // debt 1 000 − 500 paid + 2 380 new = 2 880 ≤ limit 3 000: no warning.
      final invoice = await build(balance: const Money.dinars(1000), open: oldInvoices)(SaleRequest(
        items: twoBottles,
        paymentMode: PaymentMode.credit,
        client: limitedKarim,
        dueDate: dueDate,
        oldDebtPayment: const Money.dinars(500),
      ));
      expect(invoice.balanceDue, const Money.dinars(2380));
    });
  });

  group('profit', () {
    test('is selling price HT minus purchase price, TVA excluded', () async {
      final invoice = await build()(const SaleRequest(items: twoBottles, paymentMode: PaymentMode.cash));

      // (1 000 − 900) × 2 bottles
      expect(invoice.profit, const Money.dinars(200));
      expect(invoice.lines.single.unitCost, const Money.dinars(900));
    });
  });

  group('stock and cart', () {
    test('rejects a sale above the available stock', () {
      expect(
        () => build()(const SaleRequest(
          items: [SaleItem(productId: 'oil', quantity: 99)],
          paymentMode: PaymentMode.cash,
        )),
        throwsA(isA<InsufficientStockException>()),
      );
      expect(sales.saved, isEmpty);
    });

    test('rejects an empty cart', () {
      expect(
        () => build()(const SaleRequest(items: [], paymentMode: PaymentMode.cash)),
        throwsA(isA<EmptyCartException>()),
      );
    });
  });

  test('writes amounts in French', () {
    const words = FrenchAmountInWords();
    expect(
      words.convert(const Money.dinars(5593)),
      'cinq mille cinq cent quatre-vingt-treize dinars algériens',
    );
    expect(words.convert(const Money.dinars(80)), 'quatre-vingts dinars algériens');
  });
}
