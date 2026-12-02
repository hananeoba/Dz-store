import '../entities/purchase.dart';

abstract interface class PurchaseRepository {
  /// Saves the purchase and increases the stock of every line, atomically.
  Future<void> save(Purchase purchase);
}
