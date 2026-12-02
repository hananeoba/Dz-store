import '../../../core/data/app_database.dart';
import '../../../core/domain/money.dart';
import '../domain/entities/client.dart';
import '../domain/repositories/client_repository.dart';

Client clientFromRow(Map<String, Object?> row) {
  final limit = row['credit_limit'] as int?;
  return Client(
    id: row['id']! as String,
    name: row['name']! as String,
    phone: row['phone']! as String,
    address: row['address'] as String?,
    nif: row['nif'] as String?,
    rc: row['rc'] as String?,
    creditLimit: limit == null ? null : Money.centimes(limit),
  );
}

final class SqliteClientRepository implements ClientRepository {
  const SqliteClientRepository(this._database);

  final AppDatabase _database;

  @override
  Future<void> add(Client client) async {
    final db = await _database.instance;
    await db.insert('clients', {
      'id': client.id,
      'name': client.name,
      'phone': client.phone,
      'address': client.address,
      'nif': client.nif,
      'rc': client.rc,
      'credit_limit': client.creditLimit?.centimes,
    });
  }

  @override
  Future<List<Client>> getAll() async {
    final db = await _database.instance;
    final rows = await db.query('clients', orderBy: 'name COLLATE NOCASE');
    return rows.map(clientFromRow).toList();
  }

  @override
  Future<Client?> findByPhone(String phone) async {
    final db = await _database.instance;
    final rows = await db.query('clients', where: 'phone = ?', whereArgs: [phone], limit: 1);
    return rows.isEmpty ? null : clientFromRow(rows.first);
  }
}
