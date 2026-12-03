import '../entities/day_report.dart';
import '../repositories/day_report_reader.dart';

final class GetDayReport {
  const GetDayReport(this._reader);

  final DayReportReader _reader;

  Future<DayReport> call(DateTime day) => _reader.reportFor(day);
}
