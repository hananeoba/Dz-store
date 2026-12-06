import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../../core/data/app_database.dart';
import '../domain/backup_service.dart';

final class SqliteBackupService implements BackupService {
  const SqliteBackupService(this._database);

  final AppDatabase _database;

  /// Tables a file must contain to be accepted as a Stock DZ backup.
  static const _required = {'products', 'clients', 'invoices', 'invoice_lines', 'payments'};

  /// Newest schema this build understands (keep equal to `AppDatabase` version).
  static const _maxVersion = 3;

  @override
  Future<String> createBackup() async {
    final db = await _database.instance;
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    final out = File(p.join(Directory.systemTemp.path, 'stock_dz_$stamp.db'));
    if (await out.exists()) await out.delete();

    try {
      // One consistent snapshot, even while the database is in use.
      await db.execute("VACUUM INTO '${out.path.replaceAll("'", "''")}'");
    } catch (_) {
      // Old SQLite without VACUUM INTO: flush the journal, then copy the file.
      await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
      await File(await _database.path).copy(out.path);
    }
    return out.path;
  }

  @override
  Future<void> restore(String path) async {
    await _validate(path);

    final current = await _database.path;
    final safety = File('$current.avant-restauration');

    await _database.close();
    // Keep the data that is being replaced, in case the restore goes wrong.
    if (await File(current).exists()) await File(current).copy(safety.path);
    // Stale journal files from the old database must not be replayed on the new one.
    for (final suffix in ['-wal', '-shm', '-journal']) {
      final extra = File('$current$suffix');
      if (await extra.exists()) await extra.delete();
    }
    await File(path).copy(current);

    // Reopen now: this also upgrades an older backup to the current schema.
    try {
      await _database.instance;
    } catch (_) {
      if (await safety.exists()) {
        await safety.copy(current);
        await _database.instance;
      }
      throw const BackupException('Restauration impossible : vos données actuelles ont été conservées.');
    }
  }

  Future<void> _validate(String path) async {
    if (!await File(path).exists()) {
      throw const BackupException('Fichier introuvable.');
    }
    Database? check;
    try {
      check = await openDatabase(path, readOnly: true, singleInstance: false);
      final rows = await check.rawQuery("SELECT name FROM sqlite_master WHERE type = 'table'");
      final tables = rows.map((row) => row['name']! as String).toSet();
      if (!tables.containsAll(_required)) {
        throw const BackupException("Ce fichier n'est pas une sauvegarde Stock DZ.");
      }
      final version = await check.getVersion();
      if (version > _maxVersion) {
        throw const BackupException("Cette sauvegarde vient d'une version plus récente de l'application. Mettez l'application à jour.");
      }
    } on BackupException {
      rethrow;
    } catch (_) {
      throw const BackupException("Ce fichier n'est pas une sauvegarde Stock DZ.");
    } finally {
      await check?.close();
    }
  }
}
