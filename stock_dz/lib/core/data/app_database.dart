import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Local-first storage: the shop keeps working without a connection.
/// Money is stored as integer centimes.
///
/// A client's debt is never stored: it is `SUM(total_ttc - amount_paid)` over
/// their invoices (see `SqliteDebtRepository`).
final class AppDatabase {
  Database? _database;

  Future<Database> get instance async => _database ??= await _open();

  /// Where the database file lives on the phone.
  Future<String> get path async => join(await getDatabasesPath(), 'stock_dz.db');

  /// Closes the connection; the next use of [instance] opens the file again
  /// (used by "restore a backup", which swaps the file underneath).
  Future<void> close() async {
    final db = _database;
    _database = null;
    await db?.close();
  }

  Future<Database> _open() async {
    final path = await this.path;
    return openDatabase(
      path,
      version: 3,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _createSchema,
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) await _createShopProfile(db);
        if (oldVersion < 3) await _addInvoiceLineCost(db);
      },
    );
  }

  static Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        barcode TEXT NOT NULL UNIQUE,
        category TEXT NOT NULL,
        purchase_price INTEGER NOT NULL,
        sale_price_ht INTEGER NOT NULL,
        quantity INTEGER NOT NULL CHECK (quantity >= 0),
        low_stock_threshold INTEGER NOT NULL,
        vat_percent INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE clients (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT NOT NULL UNIQUE,
        address TEXT,
        nif TEXT,
        rc TEXT,
        credit_limit INTEGER
      )''');
    await db.execute('''
      CREATE TABLE invoices (
        number TEXT PRIMARY KEY,
        issued_at TEXT NOT NULL,
        client_id TEXT REFERENCES clients(id),
        customer_name TEXT NOT NULL,
        payment_mode TEXT NOT NULL,
        payment_method TEXT NOT NULL,
        total_ttc INTEGER NOT NULL,
        amount_paid INTEGER NOT NULL CHECK (amount_paid >= 0 AND amount_paid <= total_ttc),
        due_date TEXT
      )''');
    await db.execute('CREATE INDEX idx_invoices_client ON invoices(client_id)');
    await db.execute('''
      CREATE TABLE invoice_lines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_number TEXT NOT NULL REFERENCES invoices(number),
        product_id TEXT NOT NULL REFERENCES products(id),
        product_name TEXT NOT NULL,
        unit_price_ht INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        vat_percent INTEGER NOT NULL,
        unit_cost INTEGER NOT NULL DEFAULT 0
      )''');
    await db.execute('''
      CREATE TABLE payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_id TEXT NOT NULL REFERENCES clients(id),
        amount INTEGER NOT NULL CHECK (amount > 0),
        method TEXT NOT NULL,
        paid_at TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE purchases (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supplier_name TEXT NOT NULL,
        purchased_at TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE purchase_lines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        purchase_id INTEGER NOT NULL REFERENCES purchases(id),
        product_id TEXT NOT NULL REFERENCES products(id),
        quantity INTEGER NOT NULL,
        unit_cost INTEGER NOT NULL
      )''');
    await _createShopProfile(db);
  }

  /// v3: remember the purchase price on each sold line so the daily profit is
  /// exact. Lines sold before this version get the product's current price.
  static Future<void> _addInvoiceLineCost(Database db) async {
    await db.execute('ALTER TABLE invoice_lines ADD COLUMN unit_cost INTEGER NOT NULL DEFAULT 0');
    await db.execute('''
      UPDATE invoice_lines SET unit_cost = COALESCE(
        (SELECT purchase_price FROM products WHERE products.id = invoice_lines.product_id), 0)
    ''');
  }

  /// Single-row table (`id = 1`): the shop's identity, entered by its owner.
  static Future<void> _createShopProfile(Database db) async {
    await db.execute('''
      CREATE TABLE shop_profile (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        name TEXT NOT NULL,
        owner_name TEXT NOT NULL,
        phone TEXT NOT NULL,
        address TEXT NOT NULL,
        rc TEXT NOT NULL DEFAULT '',
        nif TEXT NOT NULL DEFAULT '',
        nis TEXT NOT NULL DEFAULT '',
        ai TEXT NOT NULL DEFAULT ''
      )''');
  }
}
