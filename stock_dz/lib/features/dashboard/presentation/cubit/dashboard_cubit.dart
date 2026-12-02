import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/dashboard_stats.dart';
import '../../domain/usecases/get_dashboard_stats.dart';

final class DashboardState extends Equatable {
  const DashboardState({this.stats = DashboardStats.empty, this.loading = true, this.error});

  final DashboardStats stats;
  final bool loading;
  final String? error;

  @override
  List<Object?> get props => [stats, loading, error];
}

final class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this._getStats) : super(const DashboardState());

  final GetDashboardStats _getStats;

  Future<void> load() async {
    try {
      emit(DashboardState(stats: await _getStats(), loading: false));
    } on Object {
      emit(const DashboardState(loading: false, error: 'Impossible de charger le tableau de bord.'));
    }
  }
}
