import 'package:flutter_test/flutter_test.dart';
import 'package:stock_dz/core/domain/money.dart';
import 'package:stock_dz/features/clients/domain/entities/client.dart';
import 'package:stock_dz/features/sales/presentation/cubit/sale_state.dart';
import 'package:stock_dz/features/stock/domain/entities/product.dart';

void main() {
  const oil = Product(
    id: 'oil',
    name: 'Huile',
    barcode: 'HUI-005',
    category: 'Épicerie',
    purchasePrice: Money.dinars(900),
    salePriceHt: Money.dinars(1000),
    quantity: 24,
    lowStockThreshold: 10,
  );
  const karim = Client(id: 'c1', name: 'Karim', phone: '0550123456');

  SaleState withCart({Money? oldPayment}) => SaleState(
        items: const [CartItem(product: oil, quantity: 1)], // 1 190 TTC
        client: karim,
        oldDebt: const Money.dinars(1500),
        oldDebtPayment: oldPayment,
      );

  test('the total received adds the old-debt payment to the bill', () {
    final state = withCart(oldPayment: const Money.dinars(1000));
    expect(state.paidNow, const Money.dinars(1190));
    expect(state.totalReceived, const Money.dinars(2190));
    expect(state.oldDebtRemaining, const Money.dinars(500));
    expect(state.canSubmit, isTrue);
  });

  test('cannot pay more than the old debt', () {
    final state = withCart(oldPayment: const Money.dinars(1600));
    expect(state.oldDebtPaymentTooHigh, isTrue);
    expect(state.canSubmit, isFalse);
  });

  test('the payment is ignored when no client is selected', () {
    final state = withCart(oldPayment: const Money.dinars(1000)).copyWith(clearClient: true);
    expect(state.oldDebtPaid, Money.zero);
  });

  test('clearing the payment works', () {
    final state = withCart(oldPayment: const Money.dinars(1000)).copyWith(clearOldDebtPayment: true);
    expect(state.oldDebtPayment, isNull);
    expect(state.totalReceived, const Money.dinars(1190));
  });
}
