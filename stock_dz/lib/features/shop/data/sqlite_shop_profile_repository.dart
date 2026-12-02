import 'package:sqflite/sqflite.dart';

import '../../../core/data/app_database.dart';
import '../../sales/domain/entities/shop_profile.dart';
import '../domain/repositories/shop_profile_repository.dart';

/// The profile is a single row (`id = 1`) in the `shop_profile` table.
final class SqliteShopProfileRepository implements ShopProfileRepository {
  const SqliteShopProfileRepository(this._database);

  final AppDatabase _database;

  @override
  Future<ShopProfile?> find() async {
    final db = await _database.instance;
    final rows = await db.query('shop_profile', where: 'id = 1', limit: 1);
    if (rows.isEmpty) return null;

    final row = rows.first;
    return ShopProfile(
      name: row['name']! as String,
      ownerName: row['owner_name']! as String,
      phone: row['phone']! as String,
      address: row['address']! as String,
      rc: row['rc']! as String,
      nif: row['nif']! as String,
      nis: row['nis']! as String,
      ai: row['ai']! as String,
    );
  }

  @override
  Future<void> save(ShopProfile profile) async {
    final db = await _database.instance;
    await db.insert(
      'shop_profile',
      {
        'id': 1,
        'name': profile.name,
        'owner_name': profile.ownerName,
        'phone': profile.phone,
        'address': profile.address,
        'rc': profile.rc,
        'nif': profile.nif,
        'nis': profile.nis,
        'ai': profile.ai,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
