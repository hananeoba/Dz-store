import '../../../../core/errors/exceptions.dart';
import '../entities/purchase.dart';
import '../repositories/purchase_repository.dart';

final class PurchaseStock {
  const PurchaseStock(this._purchases);

  final PurchaseRepository _purchases;

  Future<void> call(Purchase purchase) {
    if (purchase.lines.isEmpty) throw const EmptyCartException();
    return _purchases.save(purchase);
  }
}
