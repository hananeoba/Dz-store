import 'package:equatable/equatable.dart';

import '../../../../core/domain/money.dart';
import '../../../../core/errors/exceptions.dart';

/// TVA rates in force in Algeria. Check them with your accountant before
/// release: they can change with each finance law.
enum VatRate {
  standard(19),
  reduced(9),
  exempt(0);

  const VatRate(this.percent);
  final int percent;
}

final class Product extends Equatable {
  const Product({
    required this.id,
    required this.name,
    required this.barcode,
    required this.category,
    required this.purchasePrice,
    required this.salePriceHt,
    required this.quantity,
    required this.lowStockThreshold,
    this.vatRate = VatRate.standard,
  });

  final String id;
  final String name;
  final String barcode;
  final String category;
  final Money purchasePrice;
  final Money salePriceHt;
  final int quantity;
  final int lowStockThreshold;
  final VatRate vatRate;

  bool get isOutOfStock => quantity == 0;
  bool get isLowStock => quantity > 0 && quantity <= lowStockThreshold;

  /// Throws [InsufficientStockException] when [units] cannot be served.
  void ensureAvailable(int units) {
    if (units > quantity) {
      throw InsufficientStockException(
        productName: name,
        requested: units,
        available: quantity,
      );
    }
  }

  @override
  List<Object?> get props => [id, name, barcode, category, purchasePrice, salePriceHt, quantity, lowStockThreshold, vatRate];
}
