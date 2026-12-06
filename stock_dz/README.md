# Stock DZ — Flutter

Gestion de stock pour commerçants algériens : produits, achats (stock +), ventes (stock −), factures PDF, clients et dettes (crédit / versement).

## Run

```bash
flutter pub get
flutter test
flutter run
```

Add `ios`/`android` platforms with `flutter create .` if the folders are missing.

## Payment modes

| Mode | Paid now | Becomes debt | Needs |
|---|---|---|---|
| **Espèces** (cash) | total | 0 | nothing (client optional) |
| **Crédit** | 0 | total | client + due date |
| **Versement** | amount typed (0 < x < total) | total − x | client + due date |

Later, each client payment is recorded with `RecordRepayment`. It is applied to the **oldest unpaid invoices first** (`RepaymentAllocator`).

A client's debt is never stored as a number. It is always `SUM(total_ttc − amount_paid)` over their invoices, so it cannot get out of sync.

**Credit limit** (optional per client) is a warning, not a block: `SellProducts` throws `CreditLimitExceededException`, the cubit goes to `SaleStatus.limitExceeded`, the UI asks "continue?", and calls `confirm(overrideLimit: true)`.

## Architecture (clean architecture, feature-first)

```
lib/
├── core/
│   ├── domain/        Money (centimes), MoneyFormatter, PaymentMethod, IdGenerator
│   ├── errors/        DomainException (sealed)
│   ├── data/          AppDatabase (SQLite, offline-first), date codec, id generator
│   ├── theme/         AppColors, AppTheme
│   └── widgets/       QuantityStepper
├── features/
│   ├── stock/         Product, ProductRepository, AddProduct
│   ├── purchase/      Purchase, PurchaseStock                       (stock +)
│   ├── clients/       domain: Client, ClientSummary, Repayment, LedgerEntry,
│   │                          RepaymentAllocator,
│   │                          AddClient, GetClientSummaries,
│   │                          GetClientHistory, RecordRepayment
│   │                  data:   SqliteClientRepository, SqliteDebtRepository
│   └── sales/         domain: Invoice (PaymentMode), SellProducts, ...
│                      data:   SqliteSaleRepository (stock −), PdfInvoiceGenerator
│                      presentation: SaleCubit / SaleState
└── injection_container.dart   composition root (get_it)
```

Dependency rule: `presentation → domain ← data`. The domain imports no SQLite or PDF code.

## SOLID, where to look

| Principle | Example |
|---|---|
| Single responsibility | One use case per action; `RepaymentAllocator` only decides who gets paid |
| Open/closed | New payment instrument = new enum value; no use case changes |
| Liskov | Every repository can be replaced by a fake (`test/`) |
| Interface segregation | `ClientBalanceReader` (1 method, used by sales), `ClientLedgerReader` (lists), `RepaymentRepository` (repay); one SQLite class implements the three |
| Dependency inversion | Use cases depend on abstractions; `injection_container.dart` picks implementations |

## Screens ↔ code

| Design artboard | Code to build next |
|---|---|
| 5 · Vente | page using `SaleCubit` (modes, client, amount, due date) |
| 7 · Clients et dettes | page using `GetClientSummaries(filter)` |
| 8 · Fiche client | page using `GetClientHistory` + `ClientSummary` |
| 9 · Versement | page using `RecordRepayment` (returns the allocations to display) |
| 10 · Nouveau client | page using `AddClient`, then `SaleCubit.selectClient` |

## Notes

- Money is an integer number of centimes (`Money`), never a `double`.
- A sale is checked in the use case, then saved with the stock decrease in **one SQL transaction**; the `UPDATE … WHERE quantity >= ?` guard rolls everything back if stock changed in between.
- The database schema is version 1 and not released yet, so it was edited in place. After a first release, add migrations.
- TVA rates, mandatory invoice mentions and the *droit de timbre* on cash payments must be confirmed with an accountant (not implemented).
- Tests were written but not executed in my workspace (no Flutter installed). Run `flutter test` first.

## Next steps

1. Build the pages from the design artboards.
2. `ClientsCubit`, `ClientDetailCubit`, `RepaymentCubit`, `AddProductCubit`, `PurchaseCubit`, following `SaleCubit`.
3. Local notification on due dates (optional, `flutter_local_notifications`).
4. Settings screen for the shop profile (RC, NIF, NIS, AI).

## Screens ↔ design artboards

| Artboard | Page |
|---|---|
| 1 Tableau de bord | `dashboard_page.dart` |
| 2 Produits | `products_page.dart` |
| 3 Nouveau produit | `add_product_page.dart` |
| 4 Achat | `purchase_page.dart` |
| 5 Vente | `sale_page.dart` |
| 6 Facture | `invoice_page.dart` (+ `invoices_page.dart`, tab Factures) |
| 7 Clients | `clients_page.dart` |
| 8 Fiche client | `client_detail_page.dart` |
| 9 Versement | `repayment_page.dart` |
| 10 Nouveau client | `new_client_page.dart` |

`HomeShell` (bottom bar) hosts the five tabs.

## Platform setup (barcode scanner, call button)

* Android `android/app/src/main/AndroidManifest.xml`: `<uses-permission android:name="android.permission.CAMERA"/>` and, inside `<manifest>`, `<queries><intent><action android:name="android.intent.action.DIAL"/><data android:scheme="tel"/></intent></queries>`.
* iOS `ios/Runner/Info.plist`: `NSCameraUsageDescription`, and `tel` under `LSApplicationQueriesSchemes`.

## Status

The code was written without a Flutter SDK available, so it has **not been compiled or run**. First run:

```
flutter create . --platforms=android,ios   # if the platform folders are missing
flutter pub get
flutter analyze
flutter test
```

Send me the first analyzer errors and I will fix them.

## Shop profile

On first launch the app asks the owner for the shop name, their name, phone and
address (RC / NIF / NIS / AI optional). It is stored in SQLite (`shop_profile`,
single row), printed on invoices and editable from the gear icon on the home screen.

## Point of sale, old credit and daily profit

- **Scanner les produits** (Vente tab): the camera stays open and every barcode goes straight into the cart; the cart is shown under the camera. A search box also accepts a typed code, and a USB/Bluetooth barcode scanner works there too (it "types" the code and presses Enter).
- **Ancien crédit**: when a client is selected, their previous debt is shown. The cashier can enter an amount larger than the new bill ("Régler l'ancien crédit"); it is spread over the oldest unpaid invoices first and saved in the same transaction as the sale.
- **Ventes du jour → bénéfice**: tap the card on the home screen. Profit = selling price HT − purchase price, on what was sold that day. The purchase price is stored on each invoice line (database v3), so a later price change does not rewrite past profit. Lines sold before v3 use the product's current purchase price.

## Brand, launcher icon and home-screen widget

- **Logo**: a crate with a barcode on its front, green `#0B6B3A` with an amber lid. Sources and PNGs are in `branding/` (`icon-512.png` for the Play Store). In the app it is drawn by `BrandLogo` (splash/loading and first-run screen).
- **Android files live in `branding/android`** because `android/` is generated by CI. `branding/apply_android_branding.py` (run by the workflow) copies the launcher icons (adaptive + legacy), the widget layout, a `MainActivity` that carries the widget buttons into the app, sets the app name to "Stock DZ" and registers the widget in the manifest.
- **Widget** (add it from the phone's widget list): sales and profit of the day, client debts, low-stock count, and two buttons, "Nouvelle vente" and "Scanner". Tapping a figure opens the matching screen. The app refreshes the figures when you leave it. It talks to Android through one MethodChannel, `stockdz/native`, with no extra plugin.

## Mises à jour sans perte de données

Two things protect the shop's data when a new version is installed:

1. **Database migrations** (`lib/core/data/app_database.dart`). The database is
   versioned; each release adds a numbered step (`ALTER TABLE` / `CREATE TABLE`)
   and never recreates or drops tables. Rule for every new feature: bump
   `version`, add an `if (oldVersion < N)` step, keep `SqliteBackupService._maxVersion` equal.
2. **A permanent signing key.** Android installs an APK over the old app (keeping
   its data) only if both are signed with the same key. CI regenerates `android/`
   on every run, so without a key each build gets a new debug key and the user
   must uninstall first (= data lost). `branding/apply_android_signing.py` signs
   with a fixed key taken from GitHub secrets.

### One-time setup of the signing key

```bash
keytool -genkeypair -v -keystore stockdz-release.keystore -alias stockdz \
  -keyalg RSA -keysize 2048 -validity 36500
base64 -w0 stockdz-release.keystore      # macOS: base64 -i stockdz-release.keystore
```

GitHub → Settings → Secrets and variables → Actions → New repository secret:

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | output of the `base64` command |
| `ANDROID_KEYSTORE_PASSWORD` | the password chosen in `keytool` |
| `ANDROID_KEY_ALIAS` | `stockdz` |
| `ANDROID_KEY_PASSWORD` | same password (can be omitted) |

**Keep `stockdz-release.keystore` and its password in a safe place (not in the
repo).** If they are lost, installed apps can never be updated again. Each CI run
prints the certificate SHA-256: it must be the same in every build.

### Backup / restore

Accueil → cloud icon → *Sauvegarde*: exports the whole database to one file
(shared by WhatsApp / e-mail / Drive) and restores it on the same or a new phone.
The file is checked before use, the current data is copied to
`stock_dz.db.avant-restauration` first, and the app restarts afterwards.
