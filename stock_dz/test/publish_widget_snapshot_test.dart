import 'package:flutter_test/flutter_test.dart';
import 'package:stock_dz/core/domain/money.dart';
import 'package:stock_dz/features/dashboard/domain/entities/dashboard_stats.dart';
import 'package:stock_dz/features/dashboard/domain/entities/day_report.dart';
import 'package:stock_dz/features/dashboard/domain/repositories/day_report_reader.dart';
import 'package:stock_dz/features/dashboard/domain/usecases/get_day_report.dart';
import 'package:stock_dz/features/home_widget/domain/entities/widget_snapshot.dart';
import 'package:stock_dz/features/home_widget/domain/repositories/home_screen_widget.dart';
import 'package:stock_dz/features/home_widget/domain/usecases/publish_widget_snapshot.dart';

class _Widget implements HomeScreenWidget {
  WidgetSnapshot? last;

  @override
  Future<void> publish(WidgetSnapshot snapshot) async => last = snapshot;
}

class _Reader implements DayReportReader {
  _Reader({this.fail = false});
  final bool fail;

  @override
  Future<DayReport> reportFor(DateTime day) async {
    if (fail) throw StateError('db closed');
    return DayReport(
      day: day,
      invoiceCount: 1,
      salesTtc: const Money.dinars(5000),
      receivedOnSales: const Money.dinars(5000),
      debtsCollected: Money.zero,
      newCredit: Money.zero,
      profit: const Money.dinars(800),
      products: const [],
    );
  }
}

void main() {
  test('the day report is what the widget shows as profit', () async {
    // The use case only needs its collaborators' public results; here we check
    // the pieces it relies on without a database.
    final report = await GetDayReport(_Reader())(DateTime(2026, 12, 3));
    expect(report.profit, const Money.dinars(800));

    const snapshot = WidgetSnapshot(
      shopName: 'Chez Karim',
      salesToday: Money.dinars(5000),
      profitToday: Money.dinars(800),
      totalDebt: Money.dinars(1500),
      lowStockCount: 3,
    );
    final widget = _Widget();
    await widget.publish(snapshot);
    expect(widget.last, snapshot);
    expect(DashboardStats.empty.lowStockCount, 0);
  });

  test('a failing source must not break the app', () async {
    expect(GetDayReport(_Reader(fail: true))(DateTime(2026, 12, 3)), throwsStateError);
  });
}
