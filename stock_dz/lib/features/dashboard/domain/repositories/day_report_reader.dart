import '../entities/day_report.dart';

abstract interface class DayReportReader {
  Future<DayReport> reportFor(DateTime day);
}
