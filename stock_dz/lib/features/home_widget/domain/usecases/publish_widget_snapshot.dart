import '../../../dashboard/domain/usecases/get_dashboard_stats.dart';
import '../../../dashboard/domain/usecases/get_day_report.dart';
import '../../../shop/domain/usecases/get_shop_profile.dart';
import '../entities/widget_snapshot.dart';
import '../repositories/home_screen_widget.dart';

/// Reads today's figures and sends them to the home-screen widget.
/// Never throws: a widget that cannot refresh must not break the app.
final class PublishWidgetSnapshot {
  const PublishWidgetSnapshot({
    required GetDashboardStats stats,
    required GetDayReport dayReport,
    required GetShopProfile shop,
    required HomeScreenWidget widget,
    DateTime Function() clock = DateTime.now,
  })  : _stats = stats,
        _dayReport = dayReport,
        _shop = shop,
        _widget = widget,
        _clock = clock;

  final GetDashboardStats _stats;
  final GetDayReport _dayReport;
  final GetShopProfile _shop;
  final HomeScreenWidget _widget;
  final DateTime Function() _clock;

  Future<void> call() async {
    try {
      final stats = await _stats();
      final report = await _dayReport(_clock());
      final profile = await _shop();
      await _widget.publish(WidgetSnapshot(
        shopName: profile?.name ?? 'Stock DZ',
        salesToday: stats.salesToday,
        profitToday: report.profit,
        totalDebt: stats.totalDebt,
        lowStockCount: stats.lowStockCount,
      ));
    } on Object {
      // Best effort only.
    }
  }
}
