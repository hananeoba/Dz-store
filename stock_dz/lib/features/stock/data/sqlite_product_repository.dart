import 'package:sqflite/sqflite.dart';

import '../../../core/data/app_database.dart';
import '../../../core/domain/money.dart';
import '../../../core/errors/exceptions.dart';
import '../domain/entities/product.dart';
import '../domain/repositories/product_repository.dart';

final class SqliteProductRepository implements ProductRepository {
  const SqliteProductRepository(this._database);

  final AppDatabase _database;

  @override
  Future<void> add(Product product) async {
    final db = await _database.instance;
    try {
      await db.insert('products', _toRow(product), conflictAlgorithm: ConflictAlgorithm.abort);
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw const InvalidProductException('Ce code-barres existe déjà.');
      }
      rethrow;
    }
  }

  @override
  Future<List<Product>> getAll() async {
    final db = await _database.instance;
    final rows = await db.query('products', orderBy: 'name COLLATE NOCASE');
    return rows.map(_fromRow).toList();
  }

  @override
  Future<List<Product>> getByIds(Iterable<String> ids) async {
    final idList = ids.toList();
    if (idList.isEmpty) return const [];

    final db = await _database.instance;
    final placeholders = List.filled(idList.length, '?').join(',');
    final rows = await db.query('products', where: 'id IN ($placeholders)', whereArgs: idList);
    return rows.map(_fromRow).toList();
  }

  Map<String, Object?> _toRow(Product product) => {
        'id': product.id,
        'name': product.name,
        'barcode': product.barcode,
        'category': product.category,
        'purchase_price': product.purchasePrice.centimes,
        'sale_price_ht': product.salePriceHt.centimes,
        'quantity': product.quantity,
        'low_stock_threshold': product.lowStockThreshold,
        'vat_percent': product.vatRate.percent,
      };

  Product _fromRow(Map<String, Object?> row) => Product(
        id: row['id']! as String,
        name: row['name']! as String,
        barcode: row['barcode']! as String,
        category: row['category']! as String,
        purchasePrice: Money.centimes(row['purchase_price']! as int),
        salePriceHt: Money.centimes(row['sale_price_ht']! as int),
        quantity: row['quantity']! as int,
        lowStockThreshold: row['low_stock_threshold']! as int,
        vatRate: VatRate.values.firstWhere((rate) => rate.percent == row['vat_percent']),
      );
}
