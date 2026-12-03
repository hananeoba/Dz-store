import 'package:equatable/equatable.dart';

import '../../../../core/domain/money.dart';

/// The few figures shown by the home-screen widget.
final class WidgetSnapshot extends Equatable {
  const WidgetSnapshot({
    required this.shopName,
    required this.salesToday,
    required this.profitToday,
    required this.totalDebt,
    required this.lowStockCount,
  });

  final String shopName;
  final Money salesToday;
  final Money profitToday;
  final Money totalDebt;
  final int lowStockCount;

  @override
  List<Object?> get props => [shopName, salesToday, profitToday, totalDebt, lowStockCount];
}
