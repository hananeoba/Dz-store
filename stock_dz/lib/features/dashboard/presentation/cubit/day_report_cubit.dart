import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/day_report.dart';
import '../../domain/usecases/get_day_report.dart';

final class DayReportState extends Equatable {
  const DayReportState({required this.day, this.report, this.loading = true, this.error});

  final DateTime day;
  final DayReport? report;
  final bool loading;
  final String? error;

  @override
  List<Object?> get props => [day, report, loading, error];
}

final class DayReportCubit extends Cubit<DayReportState> {
  DayReportCubit(this._getReport, {DateTime Function() clock = DateTime.now})
      : _clock = clock,
        super(DayReportState(day: _dateOnly(clock())));

  final GetDayReport _getReport;
  final DateTime Function() _clock;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool get isToday => state.day == _dateOnly(_clock());

  Future<void> load([DateTime? day]) async {
    final target = day ?? state.day;
    emit(DayReportState(day: target, report: state.report, loading: true));
    try {
      emit(DayReportState(day: target, report: await _getReport(target), loading: false));
    } on Object {
      emit(DayReportState(day: target, loading: false, error: 'Impossible de charger la journée.'));
    }
  }

  /// [delta] = -1 for yesterday, +1 for tomorrow. Never goes past today.
  Future<void> shift(int delta) async {
    final next = DateTime(state.day.year, state.day.month, state.day.day + delta);
    if (next.isAfter(_dateOnly(_clock()))) return;
    await load(next);
  }
}
