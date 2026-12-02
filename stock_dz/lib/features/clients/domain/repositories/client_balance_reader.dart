import '../../../../core/domain/money.dart';

/// The only thing a sale needs to know about debts: how much a client owes.
/// Kept tiny on purpose (interface segregation).
abstract interface class ClientBalanceReader {
  Future<Money> balanceOf(String clientId);
}
