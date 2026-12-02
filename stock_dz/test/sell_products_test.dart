import 'package:flutter_test/flutter_test.dart';
import 'package:stock_dz/core/domain/money.dart';
import 'package:stock_dz/core/errors/exceptions.dart';
import 'package:stock_dz/features/clients/domain/entities/client.dart';
import 'package:stock_dz/features/clients/domain/repositories/client_balance_reader.dart';
import 'package:stock_dz/features/sales/data/french_amount_in_words.dart';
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

  @override
  Future<String> nextInvoiceNumber() async => 'FA-2026-0001';

  @override
  Future<void> save(Invoice invoice) async => saved.add(invoice);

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

  SellProducts build({Money balance = Money.zero}) {
    sales = _FakeSales();
    return SellProducts(
      products: _FakeProducts([oil]),
      sales: sales,
      balances: _FakeBalances(balance),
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
