import 'package:flutter_test/flutter_test.dart';
import 'package:stock_dz/core/domain/money.dart';
import 'package:stock_dz/features/dashboard/domain/entities/day_report.dart';
import 'package:stock_dz/features/dashboard/domain/repositories/day_report_reader.dart';
import 'package:stock_dz/features/dashboard/domain/usecases/get_day_report.dart';
import 'package:stock_dz/features/dashboard/presentation/cubit/day_report_cubit.dart';

class _FakeReader implements DayReportReader {
  final requested = <DateTime>[];

  @override
  Future<DayReport> reportFor(DateTime day) async {
    requested.add(day);
    return DayReport(
      day: day,
      invoiceCount: 2,
      salesTtc: const Money.dinars(5000),
      receivedOnSales: const Money.dinars(3000),
      debtsCollected: const Money.dinars(1000),
      newCredit: const Money.dinars(2000),
      profit: const Money.dinars(800),
      products: const [],
    );
  }
}

void main() {
  final today = DateTime(2026, 12, 3, 14, 30);

  test('the recette is what came in: sales received + old debts collected', () async {
    final report = await _FakeReader().reportFor(today);
    expect(report.cashIn, const Money.dinars(4000));
  });

  test('opens on today and can go back one day', () async {
    final reader = _FakeReader();
    final cubit = DayReportCubit(GetDayReport(reader), clock: () => today);

    await cubit.load();
    expect(cubit.isToday, isTrue);
    expect(cubit.state.report!.profit, const Money.dinars(800));

    await cubit.shift(-1);
    expect(cubit.state.day, DateTime(2026, 12, 2));
    expect(cubit.isToday, isFalse);
  });

  test('never goes past today', () async {
    final reader = _FakeReader();
    final cubit = DayReportCubit(GetDayReport(reader), clock: () => today);
    await cubit.load();
    reader.requested.clear();

    await cubit.shift(1);
    expect(cubit.state.day, DateTime(2026, 12, 3));
    expect(reader.requested, isEmpty);
  });
}
