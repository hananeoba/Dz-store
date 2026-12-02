import '../../../core/data/app_database.dart';
import '../domain/entities/purchase.dart';
import '../domain/repositories/purchase_repository.dart';

final class SqlitePurchaseRepository implements PurchaseRepository {
  const SqlitePurchaseRepository(this._database);

  final AppDatabase _database;

  @override
  Future<void> save(Purchase purchase) async {
    final db = await _database.instance;

    await db.transaction((txn) async {
      final purchaseId = await txn.insert('purchases', {
        'supplier_name': purchase.supplierName,
        'purchased_at': purchase.purchasedAt.toIso8601String(),
      });

      for (final line in purchase.lines) {
        await txn.insert('purchase_lines', {
          'purchase_id': purchaseId,
          'product_id': line.productId,
          'quantity': line.quantity,
          'unit_cost': line.unitCost.centimes,
        });
        await txn.rawUpdate(
          'UPDATE products SET quantity = quantity + ? WHERE id = ?',
          [line.quantity, line.productId],
        );
      }
    });
  }
}
