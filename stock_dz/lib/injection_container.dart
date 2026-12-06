import 'package:get_it/get_it.dart';

import 'core/data/app_database.dart';
import 'core/data/microsecond_id_generator.dart';
import 'core/domain/id_generator.dart';
import 'features/backup/data/sqlite_backup_service.dart';
import 'features/backup/domain/backup_service.dart';
import 'features/clients/data/sqlite_client_repository.dart';
import 'features/clients/data/sqlite_debt_repository.dart';
import 'features/clients/domain/repositories/client_balance_reader.dart';
import 'features/clients/domain/repositories/client_ledger_reader.dart';
import 'features/clients/domain/repositories/client_repository.dart';
import 'features/clients/domain/repositories/repayment_repository.dart';
import 'features/clients/domain/usecases/add_client.dart';
import 'features/clients/domain/usecases/get_client_history.dart';
import 'features/clients/domain/usecases/get_client_summaries.dart';
import 'features/clients/domain/usecases/get_clients.dart';
import 'features/clients/domain/usecases/get_open_invoices.dart';
import 'features/clients/presentation/cubit/add_client_cubit.dart';
import 'features/clients/presentation/cubit/client_detail_cubit.dart';
import 'features/clients/presentation/cubit/clients_cubit.dart';
import 'features/clients/presentation/cubit/repayment_cubit.dart';
import 'features/dashboard/data/sqlite_day_report_reader.dart';
import 'features/home_widget/data/method_channel_native.dart';
import 'features/home_widget/domain/repositories/home_screen_widget.dart';
import 'features/home_widget/domain/usecases/publish_widget_snapshot.dart';
import 'features/dashboard/domain/repositories/day_report_reader.dart';
import 'features/dashboard/domain/usecases/get_dashboard_stats.dart';
import 'features/dashboard/domain/usecases/get_day_report.dart';
import 'features/dashboard/presentation/cubit/day_report_cubit.dart';
import 'features/dashboard/presentation/cubit/dashboard_cubit.dart';
import 'features/purchase/presentation/cubit/purchase_cubit.dart';
import 'features/sales/domain/usecases/get_recent_invoices.dart';
import 'features/sales/presentation/cubit/invoices_cubit.dart';
import 'features/stock/domain/usecases/get_products.dart';
import 'features/stock/presentation/cubit/add_product_cubit.dart';
import 'features/stock/presentation/cubit/products_cubit.dart';
import 'features/clients/domain/usecases/record_repayment.dart';
import 'features/purchase/data/sqlite_purchase_repository.dart';
import 'features/purchase/domain/repositories/purchase_repository.dart';
import 'features/purchase/domain/usecases/purchase_stock.dart';
import 'features/sales/data/french_amount_in_words.dart';
import 'features/sales/data/pdf_invoice_generator.dart';
import 'features/sales/data/sqlite_sale_repository.dart';
import 'features/sales/domain/repositories/sale_repository.dart';
import 'features/sales/domain/services/amount_in_words.dart';
import 'features/sales/domain/services/invoice_document_generator.dart';
import 'features/sales/domain/usecases/sell_products.dart';
import 'features/sales/presentation/cubit/sale_cubit.dart';
import 'features/shop/data/sqlite_shop_profile_repository.dart';
import 'features/shop/domain/repositories/shop_profile_repository.dart';
import 'features/shop/domain/usecases/get_shop_profile.dart';
import 'features/shop/domain/usecases/save_shop_profile.dart';
import 'features/shop/presentation/cubit/shop_profile_cubit.dart';
import 'features/stock/data/sqlite_product_repository.dart';
import 'features/stock/domain/repositories/product_repository.dart';
import 'features/stock/domain/usecases/add_product.dart';

final sl = GetIt.instance;

/// Composition root: the only place that knows which implementation is
/// plugged behind each abstraction (dependency inversion).
void configureDependencies() {
  sl
    // Infrastructure
    ..registerLazySingleton(AppDatabase.new)
    ..registerLazySingleton<IdGenerator>(() => const MicrosecondIdGenerator())
    // Repositories (abstraction → implementation)
    ..registerLazySingleton<ProductRepository>(() => SqliteProductRepository(sl()))
    ..registerLazySingleton<PurchaseRepository>(() => SqlitePurchaseRepository(sl()))
    ..registerLazySingleton<SaleRepository>(() => SqliteSaleRepository(sl()))
    ..registerLazySingleton<ClientRepository>(() => SqliteClientRepository(sl()))
    ..registerLazySingleton<DayReportReader>(() => SqliteDayReportReader(sl()))
    ..registerLazySingleton(MethodChannelNative.new)
    ..registerLazySingleton<HomeScreenWidget>(() => sl<MethodChannelNative>())
    ..registerLazySingleton<LaunchActionSource>(() => sl<MethodChannelNative>())
    ..registerFactory(() => PublishWidgetSnapshot(stats: sl(), dayReport: sl(), shop: sl(), widget: sl()))
    ..registerLazySingleton<BackupService>(() => SqliteBackupService(sl()))
    ..registerLazySingleton<ShopProfileRepository>(() => SqliteShopProfileRepository(sl()))
    // One class implements the three small debt interfaces.
    ..registerLazySingleton(() => SqliteDebtRepository(sl()))
    ..registerLazySingleton<ClientBalanceReader>(() => sl<SqliteDebtRepository>())
    ..registerLazySingleton<ClientLedgerReader>(() => sl<SqliteDebtRepository>())
    ..registerLazySingleton<RepaymentRepository>(() => sl<SqliteDebtRepository>())
    // Services
    ..registerLazySingleton<AmountInWords>(() => const FrenchAmountInWords())
    ..registerLazySingleton<InvoiceDocumentGenerator>(
      () => PdfInvoiceGenerator(amountInWords: sl()),
    )
    // Use cases
    ..registerFactory(() => AddProduct(sl()))
    ..registerFactory(() => PurchaseStock(sl()))
    ..registerFactory(() => SellProducts(products: sl(), sales: sl(), balances: sl(), repayments: sl()))
    ..registerFactory(() => AddClient(sl(), sl()))
    ..registerFactory(() => GetClientSummaries(sl()))
    ..registerFactory(() => GetClientHistory(sl()))
    ..registerFactory(() => RecordRepayment(sl()))
    ..registerFactory(() => GetShopProfile(sl()))
    ..registerFactory(() => SaveShopProfile(sl()))
    ..registerFactory(() => GetProducts(sl()))
    ..registerFactory(() => GetClients(sl()))
    ..registerFactory(() => GetOpenInvoices(sl()))
    ..registerFactory(() => GetRecentInvoices(sl()))
    ..registerFactory(() => GetDayReport(sl()))
    ..registerFactory(() => GetDashboardStats(products: sl(), sales: sl(), ledger: sl()))
    // Presentation
    // App-wide: one shared instance, provided at the root of the widget tree.
    ..registerLazySingleton(() => ShopProfileCubit(sl(), sl()))
    ..registerFactory(() => DashboardCubit(sl()))
    ..registerFactory(() => DayReportCubit(sl()))
    ..registerFactory(() => ProductsCubit(sl()))
    ..registerFactory(() => AddProductCubit(sl(), sl()))
    ..registerFactory(() => PurchaseCubit(sl(), sl()))
    ..registerFactory(() => SaleCubit(sl(), sl(), sl(), sl()))
    ..registerFactory(() => InvoicesCubit(sl()))
    ..registerFactory(() => ClientsCubit(sl()))
    ..registerFactory(() => AddClientCubit(sl()))
    ..registerFactoryParam<ClientDetailCubit, String, void>(
      (clientId, _) => ClientDetailCubit(sl(), sl(), clientId),
    )
    ..registerFactoryParam<RepaymentCubit, String, void>(
      (clientId, _) => RepaymentCubit(sl(), sl(), clientId),
    );
}
